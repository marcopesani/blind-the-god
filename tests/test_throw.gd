extends GutTest


# Given two touching red eyes,
# when a red one lands beside them,
# then all three burst, for ten points and one blood each.
func test_three_of_a_colour_burst() -> void:
	var night := Table.night(["rr.....H."])
	var landing := night.land(Table.aim_at(night, 2, 0))
	assert_eq(Table.rows(night), [".......H."] as Array[String])
	assert_eq([landing.gained, night.score, night.blood], [30, 30, Night.BLOOD_START + 3])


# Given one red eye,
# when a red one lands beside it,
# then it stays there and nothing bursts.
func test_two_of_a_colour_stay() -> void:
	var night := Table.night(["r......H."])
	var landing := night.land(Table.aim_at(night, 1, 0))
	assert_eq(Table.rows(night), ["rr.....H."] as Array[String])
	assert_eq([landing.gained, night.candles], [0, Night.CANDLES - 1])


# Given three eyes that hang only from a group,
# when the group bursts,
# then they fall, each gives two blood, and more falls are worth much more points.
func test_eyes_cut_loose_fall() -> void:
	var night := Table.night(["bb.....H.", "g.......", "g........", "g......."], Magic.FROST)
	var landing := night.land(Table.aim_at(night, 2, 0))
	assert_eq(Table.rows(night), [".......H."] as Array[String])
	assert_eq(night.blood, Night.BLOOD_START + 3 + 3 * 2)
	assert_eq(landing.gained, 30 + 10 * 3 * 4)


# Given eyes that hang only from a heart,
# when a burst wounds the heart, they stay,
# and when it tears the heart out, they fall.
func test_hearts_hold_eyes_up() -> void:
	var night := Table.night(["gbb......", "H.......", "g........"], Magic.FROST)
	var heart := night.board.eyes[Vector2i(0, 1)]
	assert_eq(Table.aim_at(night, 3, 0).fallen, [] as Array[Eye])
	heart.life = 1
	var shot := Table.aim_at(night, 3, 0)
	assert_eq(shot.slain, [heart] as Array[Eye])
	assert_eq(shot.fallen, [night.board.eyes[Vector2i(0, 2)]] as Array[Eye])


# Given a sewn eye beside a group of its colour,
# when the group bursts,
# then the sewn eye takes no part in the match, and it opens.
func test_sewn_eye_opens_beside_a_burst() -> void:
	var night := Table.night(["Bbb....H."], Magic.FROST)
	night.land(Table.aim_at(night, 3, 0))
	assert_eq(Table.rows(night), ["b......H."] as Array[String])


# Given any night and any angle,
# when an eye is thrown,
# then it stays between the walls and stops in a free cell that touches the mass or the roof.
func test_every_throw_lands_in_a_free_attached_cell() -> void:
	var wrong: Array[String] = []
	for number in range(1, 13):
		var night := Night.new(number, Run.FIRST_CARDS, Dice.new(number))
		for step in 60:
			var angle := lerpf(Night.AIM_MARGIN, PI - Night.AIM_MARGIN, step / 59.0)
			var shot := night.plan(angle)
			var is_free := shot.cell.x in range(Board.width(shot.cell.y)) and not night.board.eyes.has(shot.cell)
			var is_attached := shot.cell.y == 0 or not night.board.eyes_beside(shot.cell).is_empty()
			var is_inside := Array(shot.points).all(func(point: Vector2) -> bool:
				return point.x > 0.499 and point.x < Board.COLS - 0.499)
			if not (is_free and is_attached and is_inside):
				wrong.append("night %d, angle %f" % [number, angle])
	assert_eq(wrong, [] as Array[String])


# Given a throw that would burst, strike and wound,
# when it is only aimed,
# then nothing changes.
func test_aiming_changes_nothing() -> void:
	var night := Table.night(["rr.......", "YC......"])
	var before := Table.rows(night)
	var shot := Table.aim_at(night, 2, 0)
	assert_eq([shot.matched.size(), shot.struck.size(), shot.wounds.size()], [2, 1, 1])
	assert_eq(Table.rows(night), before)
	assert_eq([night.blood, night.candles, night.score], [Night.BLOOD_START, Night.CANDLES, 0])


# Given a board with only red and sewn blue eyes,
# when a throw ends,
# then the claws hold only red, because blue is not open.
func test_claws_hold_only_open_colours() -> void:
	var night := Table.night(["r..BB..H."])
	night.next = Magic.VOID
	night.land(Table.aim_at(night, 1, 0))
	assert_eq([night.loaded, night.next], [Magic.FIRE, Magic.FIRE])


# Given two different eyes in the claws,
# when they are swapped,
# then the next throw uses the other one.
func test_swapped_eye_is_thrown() -> void:
	var night := Table.night(["r......H."])
	night.next = Magic.VOID
	night.swap_eyes()
	night.land(Table.aim_at(night, 1, 0))
	assert_eq(Table.rows(night), ["rv.....H."] as Array[String])
