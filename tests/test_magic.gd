extends GutTest


# Given red eyes among others,
# when they burst,
# then fire takes every eye around them, and one step further with its rite.
func test_fire_burns_what_is_around() -> void:
	assert_eq(_after(["rr.gggg.H"], Magic.FIRE, 2, 0), ["....ggg.H"] as Array[String])
	assert_eq(_after(["rr.gggg.H"], Magic.FIRE, 2, 0, &"fire"), [".....gg.H"] as Array[String])


# Given yellow eyes with a column of eyes under them,
# when they burst,
# then acid eats two rows down, and three with its rite.
func test_acid_eats_downwards() -> void:
	var hanging: Array[String] = ["yy......H", "w.......", "w........", "w.......", "w........"]
	var shot := _shot(hanging, Magic.ACID, 2, 0)
	assert_eq(_rows_of(shot.struck.keys()), [1, 2] as Array[int])
	shot = _shot(hanging, Magic.ACID, 2, 0, &"acid")
	assert_eq(_rows_of(shot.struck.keys()), [1, 2, 3] as Array[int])


# Given burned candles,
# when blue eyes burst,
# then three relight one candle, a rite adds one, and there are never more than the night has.
func test_frost_relights_candles() -> void:
	var night := Table.night(["bb.....H."], Magic.FROST)
	night.candles = 2
	night.land(Table.aim_at(night, 2, 0))
	assert_eq(night.candles, 2)
	night = Table.night(["bb.....H."], Magic.FROST)
	night.candles = 2
	night.boons[&"frost"] = 1
	night.land(Table.aim_at(night, 2, 0))
	assert_eq(night.candles, 3)
	night = Table.night(["bbbbb..H."], Magic.FROST)
	night.land(Table.aim_at(night, 5, 0))
	assert_eq(night.candles, night.candles_full)


# Given a heart two eyes away from white eyes,
# when they burst,
# then lightning destroys the eyes on the way and hits the heart.
func test_lightning_runs_to_the_heart() -> void:
	assert_eq(_after(["ww.ggHg.."], Magic.BOLT, 2, 0), [".....Hg.."] as Array[String])
	assert_eq(_shot(["ww.ggHg.."], Magic.BOLT, 2, 0).wounds.values(), [1] as Array[int])


# Given a heart further away than the group is large,
# when white eyes burst,
# then lightning stops before the heart, and its rite makes it arrive.
func test_lightning_has_a_length() -> void:
	assert_eq(_shot(["ww.ggggH."], Magic.BOLT, 2, 0).wounds.size(), 0)
	assert_eq(_shot(["ww.ggggH."], Magic.BOLT, 2, 0, &"bolt").wounds.values(), [2] as Array[int])


# Given green eyes beside open and sewn eyes,
# when they burst,
# then those become green and open, and stay.
func test_rot_turns_its_neighbours() -> void:
	assert_eq(_after(["gg.Rrr.H."], Magic.ROT, 2, 0), ["...grr.H."] as Array[String])


# Given violet eyes in the second row,
# when they burst,
# then the row where the thrown eye landed is torn out, and also the one above with the rite.
func test_void_tears_out_rows() -> void:
	assert_eq(_shot(["rrrrrrrrH", "vv.rr..."], Magic.VOID, 2, 1).struck.size(), 2)
	assert_eq(_shot(["rrrrrrrrH", "vv.rr..."], Magic.VOID, 2, 1, &"void").struck.size(), 10)


# Given a heart with one life in a cage, beside a group,
# when the group bursts,
# then the cage takes the hit, and the next hit tears the heart out.
func test_cage_takes_the_first_hit() -> void:
	var night := Table.night(["bb.C....."], Magic.FROST)
	var heart := night.board.eyes[Vector2i(3, 0)]
	heart.life = 1
	night.land(Table.aim_at(night, 2, 0))
	assert_eq([heart.life, heart.sewn, night.outcome], [1, false, Night.Outcome.NONE])
	night.board.add(Eye.new(Vector2i(0, 0), Magic.FROST))
	night.board.add(Eye.new(Vector2i(1, 0), Magic.FROST))
	night.loaded = Magic.FROST
	night.land(Table.aim_at(night, 2, 0))
	assert_eq(night.outcome, Night.Outcome.CLEARED)


# Given a heart that touches two eyes of a red group,
# when the group bursts,
# then the heart is hit once, and once more for each rite of that colour.
func test_a_group_hits_a_heart_once() -> void:
	assert_eq(_shot([".rr.....", "H......."], Magic.FIRE, 1, 1).wounds.values(), [1] as Array[int])
	assert_eq(_shot([".rr.....", "H......."], Magic.FIRE, 1, 1, &"fire").wounds.values(), [2] as Array[int])


# Given the last heart with one life, one candle, and eyes on the board,
# when a burst tears the heart out,
# then the night is won before the god can move, and each eye left gives 20 points.
func test_last_heart_wins_before_the_god_moves() -> void:
	var night := Table.night(["bb.H...gg"], Magic.FROST)
	night.board.eyes[Vector2i(3, 0)].life = 1
	night.candles = 1
	var landing := night.land(Table.aim_at(night, 2, 0))
	assert_eq(night.outcome, Night.Outcome.CLEARED)
	assert_null(landing.turn)
	assert_eq(landing.gained, 30 + 500 + 2 * 20)
	assert_eq(night.blood, Night.BLOOD_START + 3 + Night.HEART_BLOOD)


func _shot(rows: Array[String], hue: int, column: int, row: int, rite := &"") -> Shot:
	var night := Table.night(rows, hue)
	night.boons[rite] = 1
	return Table.aim_at(night, column, row)


func _after(rows: Array[String], hue: int, column: int, row: int, rite := &"") -> Array[String]:
	var night := Table.night(rows, hue)
	night.boons[rite] = 1
	night.land(Table.aim_at(night, column, row))
	return Table.rows(night)


func _rows_of(eyes: Array) -> Array[int]:
	var found: Array[int] = []
	for eye: Eye in eyes:
		found.append(eye.cell.y)
	found.sort()
	return found
