extends "res://tests/routes/level13_moves.gd"
## The thirteen rooms behind the old door of Level 13, in the order they are walked.

## the first saw of the ride passes this row going up when it is time to hang on
const SAW_ROW := 39.45


func procession() -> void:
	var l := rail(628, -9)
	hold(1)
	await till(func() -> bool: return x() > 626.6)
	tap_jump(12)
	await till(func() -> bool: return left(l) > 0, 60)
	keep([l], 70)
	await escort(l, 683.0, [[644, 648, 8], [654.7, 655.5, 15], [665, 669, 8], [673.7, 674.5, 8]], 1.5, 4.6)
	tend = []
	hold(1)
	tap_jump(16)
	await wait(14)
	await dash_to(0, -1)
	hold(1)
	await till(func() -> bool: return ground() and x() > 684.5, 90)
	keep([l], 150)
	await escort(l, 723.4, [[711, 714, 8]], 1.5, 4.6)
	hold(1)
	await till(func() -> bool: return y() > 2.7)
	await till(func() -> bool: return x() > 728.3)
	tap_jump(10)
	await till(func() -> bool: return x() > 737.0)
	hold(0)
	await till(func() -> bool: return ground())
	tap_jump(16)
	await wait(14)
	await dash_to(0, -1)
	hold(1)
	await till(func() -> bool: return ground() and x() > 738.0, 120)
	hold(0)
	await till(func() -> bool: return ly(l) > -9.5, 200)
	await escort(l, 776.6, [[748, 752, 8], [757, 763.2, 12], [767.7, 768.5, 15]], 1.5, 4.6)
	tend = []


func stones_on_light() -> void:
	hold(1)
	await till(func() -> bool: return ground() and x() > 788.5 and y() > 3.5)
	var a := lamp(807, -3)
	hold(0)
	await till(func() -> bool: return not clear(a.light_position()), 100)
	await till(func() -> bool: return clear(a.light_position()), 100)
	await wait(3)
	fire(a)
	await till(func() -> bool: return left(a) > 0, 60)
	hold(1)
	await till(func() -> bool: return x() > 822.5)
	await till(func() -> bool: return x() > 828.4)
	hold(0)
	var b := lamp(851, 0)
	await till(func() -> bool: return not clear(b.light_position()), 100)
	await till(func() -> bool: return clear(b.light_position()), 100)
	await wait(3)
	fire(b)
	await till(func() -> bool: return left(b) > 0, 60)
	hold(1)
	await till(func() -> bool: return x() > 861.0)
	hold(0)
	var c := lamp(881, -3)
	await till(func() -> bool: return not clear(c.light_position()), 100)
	await till(func() -> bool: return clear(c.light_position()), 100)
	await wait(3)
	fire(c)
	await till(func() -> bool: return left(c) > 0, 60)
	hold(1)
	await till(func() -> bool: return x() > 879.0)
	await till(func() -> bool: return x() > 882.5)
	await till(func() -> bool: return x() > 900.5)


func the_watch() -> void:
	var l: Array[Lantern] = [rail(914, -3), rail(932, -7), rail(950, -11), rail(968, -8), rail(986, -12)]
	hold(1)
	await till(func() -> bool: return x() > 904.2)
	fire(l[0])
	await till(func() -> bool: return left(l[0]) > 0 and x() > 908.6)
	tap_jump(16)
	await till(func() -> bool: return ground() and x() > 911.5)
	var steps := [[930, -2], [948, -6], [966, -3], [984, -7], [1002, -10]]
	for k in 5:
		var edge: float = steps[k][0] - 2.0
		keep([l[k]], 60)
		if k < 4:
			await escort(l[k], edge - 6.0, [], 2.6)
			keep([l[k + 1], l[k]], 130)
		await escort(l[k], edge - 0.9, [], 2.6)
		hold(0)
		if k < 4:
			await till(func() -> bool: return left(l[k + 1]) > 30 and lx(l[k + 1]) < steps[k][0] + 4.0, 200)
		hold(1)
		tap_jump(20 if k != 2 else 6)
		await till(func() -> bool: return ground() and x() > steps[k][0] - 0.5, 90)


func the_scythe() -> void:
	var l := rail(1012, -15)
	hold(1)
	await till(func() -> bool: return x() > 1005.1)
	tap_jump(12)
	await till(func() -> bool: return ground() and x() > 1009.0)
	keep([l], 100)
	var holes := [[1032, 1035], [1054, 1057]]
	var last := lx(l)
	for i in 2000:
		if dead() or x() > 1069.5:
			break
		var way := signf(lx(l) - last)
		last = lx(l)
		var aim := lx(l) + way * 1.2
		var side := 0 if absf(aim - x()) < 0.35 else (1 if aim > x() else -1)
		if ground():
			for h in holes:
				if side > 0 and x() > h[0] - 0.6 and x() < h[0] + 0.5:
					side = 1 if lx(l) + 4.4 > h[1] + 0.4 and lx(l) > h[0] + 0.4 else 0
					if side:
						hold(1)
						tap_jump(7)
				elif side < 0 and x() < h[1] + 0.6 and x() > h[1] - 0.5:
					side = -1 if lx(l) - 4.4 < h[0] - 0.4 else 0
					if side:
						hold(-1)
						tap_jump(7)
		hold(side)
		await physics_frames(1)
	tend = []
	hold(0)
	var top := 0.0
	for i in 200:
		if lx(l) < top - 0.02 and lx(l) + 4.75 - x() < 4.6:
			break
		top = lx(l)
		await physics_frames(1)
	hold(1)
	tap_jump(16)
	await till(func() -> bool: return ground() and x() > 1076.0, 80)


func crate() -> Node2D:
	return lamp(1082, -14).get_parent()


func haul(c: Node2D, l: Lantern, below := 90, stop := INF) -> void:
	hold(0)
	await till(func() -> bool: return absf(player().velocity.x) < 5.0, 20)
	if left(l) < below:
		await fire(l)
	click_at(c.global_position.x / 16.0, c.global_position.y / 16.0)
	await physics_frames(6)
	await till(func() -> bool: return absf(c.global_position.x / 16.0 - x()) < 1.75 or c.global_position.x / 16.0 > stop or left(l) < 6, 150)
	unclick()
	await physics_frames(3)


func the_bier() -> void:
	var c := crate()
	var l: Lantern = c.get_node("Lantern")
	hold(1)
	await till(func() -> bool: return x() > 1079.6)
	tap_jump(16)
	await till(func() -> bool: return x() > 1089.4)
	if ground():
		tap_jump(16)
	await wait(14)
	await dash_to(1, 0)
	await till(func() -> bool: return ground() and x() > 1100.0, 60)
	await till(func() -> bool: return x() > 1101.0)
	await haul(c, l, 200)
	hold(1)
	await till(func() -> bool: return x() > 1108.7)
	await haul(c, l, 200)
	while x() < 1136.0 and not dead():
		var rim := c.global_position.x / 16.0 + 6.4
		hold(1)
		await till(func() -> bool: return x() > rim or x() > 1137.0, 90)
		await haul(c, l, 100)
	hold(1)
	await till(func() -> bool: return x() > 1143.0)
	await haul(c, l, 60)
	hold(1)
	await till(func() -> bool: return x() > 1145.5)
	tap_jump(16)
	await wait(22)
	await dash_to(1, 0)
	await till(func() -> bool: return ground() and x() > 1160.6, 60)
	await haul(c, l, 200, 1157.2)
	hold(1)
	await till(func() -> bool: return x() > 1168.6)
	hold(0)
	await till(func() -> bool: return c.global_position.y / 16.0 > -7.2, 300)
	hold(1)
	await till(func() -> bool: return x() > 1171.0, 200)


func runaway_light() -> void:
	var l := rail(1176, -13)
	hold(1)
	await till(func() -> bool: return x() > 1172.2)
	fire(l)
	await till(func() -> bool: return x() > 1174.6)
	hold(0)
	await till(func() -> bool: return y() > 3.8)
	keep([l], 200)
	await escort(l, 1143.4, [[1166, 1162, 9], [1157, 1152, 10]], 3.0, 5.0)
	hold(0)
	await till(func() -> bool: return y() > 12.8)
	await escort(l, 1174.6, [[1149.7, 1150.5, 15], [1158, 1163, 10]], 3.0, 5.0)
	hold(0)
	await till(func() -> bool: return y() > 21.8)
	await escort(l, 1143.4, [[1168, 1164, 9], [1161, 1156, 10], [1153.3, 1152.5, 9]], 3.0, 5.0)
	hold(0)
	await till(func() -> bool: return y() > 30.8)

	await escort(l, 1174.6, [[1149.7, 1150.5, 15], [1156, 1165, 14, 12]], 3.0, 5.0)


func out_and_home() -> void:
	var l := rail(1163, 37)
	var car: Node2D = l.get_parent()
	hold(-1)
	await till(func() -> bool: return x() < 1167.0 and y() > 41.8)
	hold(0)
	await fire(l)
	var first := saw_at(1152, 40)
	var was := first.blade_position().y / 16.0
	for i in 400:
		await physics_frames(1)
		var now := first.blade_position().y / 16.0
		if now <= was and absf(now - SAW_ROW) < 0.3:
			break
		was = now
	await physics_frames(1)
	click_at(car.get_node("HookPoint").global_position.x / 16.0, car.get_node("HookPoint").global_position.y / 16.0)
	await till(func() -> bool: return lx(l) < 1120.0, 500)
	unclick()
	hold(-1)
	await till(func() -> bool: return ground(), 90)
	await till(func() -> bool: return x() < 1109.4)
	hold(0)
	await till(func() -> bool: return y() > 52.8)
	hold(1)
	var spots := [[1134.0, 0], [1141.5, 1], [1148.0, 0], [1156.5, 1]]
	for i in 1500:
		if dead() or x() > 1167.0:
			break
		var hold_back := x() > lx(l) + 8.4 and x() < 1165.0
		if spots.size() > 0:
			var spot: Array = spots[0]
			if spot[1]:
				var low := foe(spot[0], 49).body_center.y / 16.0 > 50.4
				if x() > spot[0] + 0.8:
					spots.pop_front()
				elif low and x() > spot[0] - 2.6 and x() < spot[0] - 1.2:
					hold_back = true
			elif x() > spot[0] - 0.4:
				tap_jump(9)
				spots.pop_front()
			elif x() > spot[0] - 2.2 and lx(l) + 9.0 < spot[0] + 4.0:
				hold_back = true
		hold(0 if hold_back and ground() else 1)
		await physics_frames(1)
	hold(1)
	await till(func() -> bool: return y() > 64.0, 240)
	hold(-1)
	await till(func() -> bool: return ground() and x() < 1172.0, 240)


func parked_light() -> void:
	var l := rail(1159, 60)
	hold(-1)
	await till(func() -> bool: return x() < 1166.4)
	hold(0)
	await till(func() -> bool: return lx(l) < 1144.4, 200)
	hold(-1)
	await till(func() -> bool: return x() < 1163.2)
	fire(l)
	await till(func() -> bool: return x() < 1162.3)
	await fly(-1, 1144.5, 14, 14, true)
	await till(func() -> bool: return ground(), 60)
	await till(func() -> bool: return x() < 1139.3)
	await fly(-1, 1121.0, 16, 18, true)
	await till(func() -> bool: return ground(), 60)
	var s := saw_at(1108, 64)
	var was := s.blade_position().x / 16.0
	await physics_frames(1)
	var up := 0
	var lamp_was := lx(l)
	var heading := -1.0
	for i in 1700:
		var bx := s.blade_position().x / 16.0
		if lx(l) != lamp_was:
			heading = signf(lx(l) - lamp_was)
		lamp_was = lx(l)
		# it runs on while he steps off the plate, both ways
		var rest := lx(l) + heading * 3.0
		if dead() or rest < 1092.0 and rest > 1085.5 and ground() and bx > x() + 0.4:
			break
		up -= 1
		if up == 0:
			release(&"move_up")
		if ground():
			hold(-1 if x() > 1113.3 else (1 if x() < 1112.7 else 0))
			var close := (bx - was) * 60.0 - player().velocity.x / 16.0
			if close * (x() - bx) > 0.0 and absf(bx - x()) / absf(close) < 0.30:
				press(&"move_up")
				up = 14
		else:
			push_to(1113.0, 64.8)
		was = bx
		await physics_frames(1)
	release(&"move_up")
	hold(-1)
	await till(func() -> bool: return x() < 1108.3)
	await fly(-1, 1091.5, 14, 14, true)
	await till(func() -> bool: return ground(), 60)
	hold(0)
	await till(func() -> bool: return absf(player().velocity.x) < 30.0, 30)
	hold(-1)
	await till(func() -> bool: return x() < maxf(1086.3, lx(l) - 4.9))
	await fly(-1, 1069.0, 16, 18, true)
	await till(func() -> bool: return ground(), 60)


func crypt_lamp() -> void:
	var l := rail(1056, 68)
	hold(-1)
	await till(func() -> bool: return x() < 1059.6)
	hold(0)
	await fire(l)
	keep([l], 200)
	wary = true
	await escort(l, 995.4, [[1053, 1050, 8], [1035, 1032, 8], [1017, 1014, 8]], 0.6, 4.0)
	wary = false


func two_lights() -> void:
	var left_lamp := lamp(973, 50)
	var right_lamp := lamp(992, 51)
	hold(-1)
	await till(func() -> bool: return x() < 985.0)
	hold(0)
	var way := [[987, 991, 60, right_lamp, -1.0], [974, 978, 55, left_lamp, 987.4], [987, 991, 50, right_lamp, 978.6], [974, 978, 45, left_lamp, 987.4], [987, 991, 40, right_lamp, 978.6]]
	for s in way:
		if s[2] == 40:
			hold(1)
			await till(func() -> bool: return x() > 978.0, 30)
			hold(0)
			await wait(4)
		await fire(s[3])
		if not await hop(s[0], s[1], s[2], 16, 30, 9, s[4]):
			return
	await hop(974, 978, 35, 16, 30, 9)


func between_two_lights() -> void:
	var low := rail(984, 37)
	var high := rail(984, 26)
	hold(1)
	await till(func() -> bool: return x() > 978.3, 60)
	hold(0)
	await fire(low)
	await fire(high)
	hold(-1)
	await till(func() -> bool: return x() < 976.8)
	keep([high, low], 130)
	stand = [974.0, 978.0]
	for s in [[967, 971, 35], [960, 964, 32], [953, 957, 35], [946, 950, 32], [939, 943, 35], [932, 936, 32], [925, 929, 35], [918, 923, 35]]:
		if not await hop(s[0], s[1], s[2], 14 if s[2] == 32 else 6):
			return


func three_roses() -> void:
	var one := rail(897, 62)
	var two := rail(875, 29)
	var three := rail(863, 44)
	hold(-1)
	await till(func() -> bool: return x() < 906.4)
	fire(one)
	await till(func() -> bool: return x() < 906.4)
	hold(0)
	keep([one], 200)
	await till(func() -> bool: return ly(one) > 63.0)
	hold(-1)
	await till(func() -> bool: return x() < 904.3)
	tap_jump(12)
	await till(func() -> bool: return ground() and x() < 897.5, 60)
	keep([one, two], 100)
	stand = [889.0, 896.0]
	for s in [[885, 887, 62], [879, 881, 58], [885, 887, 54], [879, 881, 50], [883, 885, 46], [889, 891, 42], [883, 885, 38], [889, 891, 34], [879, 881, 32], [870, 872, 36]]:
		if not await hop(s[0], s[1], s[2]):
			return
		if s[2] == 32:
			stand = [874.0, 881.0]
	hold(0)
	var under := Vector2(868.4, 33.3) * 16.0
	await till(func() -> bool: return clear(under), 250)
	await till(func() -> bool: return not clear(under), 250)
	hold(-1)
	await till(func() -> bool: return ground() and x() < 869.0, 90)
	hold(0)
	keep([three], 100)
	stand = [866.0, 868.0]
	for s in [[859, 862, 50], [854, 857, 52], [846, 848, 50], [841, 843, 46], [847, 849, 42], [841, 843, 38], [847, 849, 34], [852, 855, 32]]:
		if not await hop(s[0], s[1], s[2]):
			return
		if s[2] == 52:
			stand = [850.0, 857.0]
	tap_jump(16)
	await wait(12)
	await dash_to(-1, -1)
	await till(func() -> bool: return ground() and x() < 855.0, 90)


func nave() -> void:
	hold(-1)
	await till(func() -> bool: return x() < 786.0, 746)
