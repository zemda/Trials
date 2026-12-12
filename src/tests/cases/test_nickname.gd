extends TrialsTest


func test_a_player_always_gets_the_same_nickname() -> void:
	var id := "anon_1715558400.123_482913"
	check(Nickname.from_id(id) == Nickname.from_id(id), "same id, same nickname")
	check(Nickname.from_id(id) != Nickname.from_id(id + "1"), "another id, another nickname")
	metric("nickname_sample", Nickname.from_id(id))
	check(Nickname.from_id(id) == "ProudCobra09", "the mapping is stable across versions (%s)" % Nickname.from_id(id))


func test_nicknames_are_readable_and_rarely_clash() -> void:
	var pattern := RegEx.create_from_string("^[A-Z][a-z]+[A-Z][a-z]+[0-9]{2}$")
	var seen := {}
	var clashes := 0
	var longest := 0
	for i in 5000:
		var nickname := Nickname.from_id("anon_%d.5_%d" % [1715000000 + i * 977, (i * 7919) % 1000000])
		if pattern.search(nickname) == null:
			check(false, "unexpected nickname %s" % nickname)
			return
		if seen.has(nickname):
			clashes += 1
		seen[nickname] = true
		longest = maxi(longest, nickname.length())
	metric("nickname_clashes_in_5000", clashes)
	metric("nickname_longest", longest)
	check(clashes <= 25, "at most 25 clashes among 5000 players (%d)" % clashes)
	check(longest <= 20, "nicknames fit the leaderboard column (%d)" % longest)
