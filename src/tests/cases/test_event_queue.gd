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
