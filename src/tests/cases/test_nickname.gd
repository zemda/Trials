extends TrialsTest


func test_a_player_always_gets_the_same_nickname() -> void:
	var id := "anon_1715558400.123_482913"
	check(Nickname.from_id(id) == Nickname.from_id(id), "same id, same nickname")
	check(Nickname.from_id(id) != Nickname.from_id(id + "1"), "another id, another nickname")
	metric("nickname_sample", Nickname.from_id(id))
	check(Nickname.from_id(id) == "ProudCobra09", "the mapping is stable across versions (%s)" % Nickname.from_id(id))
