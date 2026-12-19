extends TrialsTest


class FakeClient extends TaloClient:
	signal answered

	var batches: Array = []
	var reply: Dictionary = {status = 200, body = {errors = []}}

	func _init() -> void:
		super("/fake")

	func make_request(_method: HTTPClient.Method, _url: String, body: Dictionary = {}, _headers: Array[String] = [], _continuity: bool = false) -> Dictionary:
		batches.append(body.events.duplicate())
		await answered
		return reply


func _events_api(client: FakeClient) -> EventsAPI:
	var api := EventsAPI.new("/v1/events")
	api.client.free()
	api.client = client
	api.add_child(client)
	return api


func _times_sent(client: FakeClient, event: String) -> int:
	var count := 0
	for batch: Array in client.batches:
		for sent: Dictionary in batch:
			if sent.name == event:
				count += 1
	return count


func test_an_event_tracked_during_a_send_goes_out_once() -> void:
	var client := FakeClient.new()
	var api := _events_api(client)
	for index in 10:
		api._queue.push_back({name = "event_%d" % index})

	api.flush()
	api._queue.push_back({name = "late"})
	api.flush()
	check(client.batches.size() == 1, "a second flush waits for the first (got %d sends)" % client.batches.size())

	client.answered.emit()
	check(client.batches.size() == 2, "the waiting events follow the answer (got %d sends)" % client.batches.size())
	client.answered.emit()

	for index in 10:
		var sent := _times_sent(client, "event_%d" % index)
		check(sent == 1, "event %d is sent once (got %d)" % [index, sent])
	check(_times_sent(client, "late") == 1, "the late event is sent once (got %d)" % _times_sent(client, "late"))
	check(api._queue.is_empty() and api._events_to_flush.is_empty(), "nothing is left queued")
	api.free()


func test_rejected_events_are_logged_and_the_queue_keeps_working() -> void:
	var client := FakeClient.new()
	client.reply = {status = 200, body = {errors = [[], ["Duplicate event"]]}}
	var api := _events_api(client)
	api._queue.push_back({name = "first"})
	api._queue.push_back({name = "second"})

	api.flush()
	client.answered.emit()
	check(not api._lock_flushes, "a rejected batch releases the queue")

	api._queue.push_back({name = "third"})
	api.flush()
	client.answered.emit()
	check(_times_sent(client, "third") == 1, "the next event still goes out")
	api.free()


func test_a_failed_request_releases_the_queue() -> void:
	var client := FakeClient.new()
	client.reply = {status = 0, body = {message = "Request failed"}}
	var api := _events_api(client)
	api._queue.push_back({name = "first"})

	api.flush()
	client.answered.emit()
	check(not api._lock_flushes, "a failed request releases the queue")
	api.free()


func test_the_same_event_twice_within_a_second_is_tracked_once() -> void:
	var props := {"level_name": "level05", "position_x": 12.0}
	GameAnalytics.is_repeat("reset", {}, 0)

	check(not GameAnalytics.is_repeat("player_died", props, 5000), "the first event is new")
	check(GameAnalytics.is_repeat("player_died", props.duplicate(), 5016), "its copy a tick later is a repeat")
	check(not GameAnalytics.is_repeat("player_died", {"level_name": "level05", "position_x": 40.0}, 5032),
			"a death somewhere else is new")
	check(not GameAnalytics.is_repeat("level_completed", props, 5040), "another event with the same props is new")
	GameAnalytics.is_repeat("player_died", props, 6000)
	check(not GameAnalytics.is_repeat("player_died", props, 7200), "the same event after a second is new")
	check(GameAnalytics.is_repeat("player_died", props, 7800), "a repeat within the second is dropped")
	check(not GameAnalytics.is_repeat("player_died", props, 8400), "a second after the one sent, the event is new again")


func test_a_death_after_the_finish_does_not_restart_the_level() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	await physics_frames(10)
	level._is_completed = true
	player().die()
	await physics_frames(5)
	check(not level._is_recreating_nodes, "a finished level is not rebuilt")
