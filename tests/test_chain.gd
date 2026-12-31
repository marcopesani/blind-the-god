extends GutTest


## Three red eyes in the corner burn five green ones, and then the violet ones are in reach.
const CORNER: Array[String] = ["H..vvvvvv", "gggvvvvv", "rr.......", "gg......"]


# Given a red group beside five green eyes,
# when the group burns them,
# then rot goes off in the next wave, and planning changes nothing.
func test_dead_eyes_light_their_magic() -> void:
	var night := Table.descent(CORNER)
	var cast := Table.cast_at(night, 2, 2)
	assert_eq(cast.waves[1].bursts[0].hue, Magic.FIRE as int)
	assert_eq(cast.waves[2].bursts[0].hue, Magic.ROT as int)
	assert_eq(Table.body_rows(night.body), CORNER)


# Given a fire that burns only three green eyes,
# when the wave is over,
# then the chain ends there.
func test_few_eyes_light_nothing() -> void:
	var night := Table.descent(["H..vvvvvv", "gggvvvvv", "rr......."])
	var cast := Table.cast_at(night, 2, 2)
	assert_false(cast.waves.any(func(wave: Cast.Wave) -> bool:
		return wave.bursts.any(func(burst: Cast.Burst) -> bool: return burst.hue == Magic.ROT)))


# Given a chain that could go on,
# when the night gives it no links,
# then only the first magic goes off.
func test_links_end_a_chain() -> void:
	var night := Table.descent(CORNER, Magic.FIRE, 0)
	assert_eq(Table.cast_at(night, 2, 2).links(), 1)


# Given a caged heart with three lives,
# when a fire beside it goes off,
# then the first hit only breaks the cage.
func test_a_cage_takes_the_first_hit() -> void:
	var night := Table.descent(["vvvvvvvvv", "vvCvvvvv", "rr......."])
	night.land(Table.cast_at(night, 2, 2))
	var heart := night.body.hearts()[0]
	assert_eq([night.body.sewn[heart], night.body.life[heart]], [0, 3])


# Given a heart with one life,
# when the magic of a group hits it,
# then the heart dies, and the night is won when it was the last one.
func test_the_last_heart_wins_the_night() -> void:
	var night := Table.descent(["vvvvvvvvv", "vvHvvvvv", "rr......."])
	night.body.life[night.body.hearts()[0]] = 1
	night.land(Table.cast_at(night, 2, 2))
	assert_eq(night.outcome, Vigil.Outcome.CLEARED)


# Given an eye that finds no group,
# when it lands,
# then it stays, no other eye changes, a candle goes out, and the next chain can be longer.
func test_a_throw_without_a_group_helps_the_next_one() -> void:
	var night := Table.descent(["Hvvvvvvvv", "gvvvvvvv"])
	night.land(Table.cast_at(night, 0, 2))
	assert_eq(Table.body_rows(night.body), ["Hvvvvvvvv", "gvvvvvvv", "r........"] as Array[String])
	assert_eq([night.candles, night.charge], [Vigil.CANDLES - 1, 1])


# Given the relic that stains, and an eye that touches a scar, a green eye and two eyes of a yellow group, one of them sewn,
# when it finds no group,
# then the green eye and the whole yellow group open and take its colour, each eye once, and nothing else changes.
func test_a_stain_spreads_to_the_groups_that_it_touches() -> void:
	var night := Table.descent(["vvyyvvvvv", "SYyvvvvv", "S.g......"], Magic.FIRE, 0, Table.marks([&"stain"]))
	var cast := Table.cast_at(night, 1, 2)
	night.land(cast)
	assert_eq(Table.body_rows(night.body), ["vvrrvvvvv", "Srrvvvvv", "Srr......"] as Array[String])
	assert_eq(cast.stained.size(), 5)


# Given the relic that stains,
# when an eye bursts with its group,
# then the eyes around it keep their colour.
func test_a_burst_stains_nothing() -> void:
	var night := Table.descent(CORNER, Magic.FIRE, 0, Table.marks([&"stain"]))
	assert_true(Table.cast_at(night, 2, 2).stained.is_empty())


# Given two throws without a group,
# when the third eye touches one single eye of another colour,
# then it is golden and bursts with it.
func test_the_third_eye_is_golden() -> void:
	var night := Table.descent(["Hvvvvvvvv", "bvvvvvvv"], Magic.FIRE)
	assert_true(Table.cast_at(night, 0, 2).is_stuck())
	night.charge = DescentNight.GOLD
	var cast := Table.cast_at(night, 0, 2)
	assert_false(cast.is_stuck())
	assert_ne(cast.hue, Magic.FIRE as int)


# Given a god that said what it will do,
# when the last candle goes out,
# then it does that, and the candles burn again.
func test_the_god_does_what_it_said() -> void:
	var night := Table.descent(["Hvvvvvvvv", "gvvvvvvv"])
	night.candles = 1
	night.intent = &"drink"
	night.blood = 20
	var landing := night.land(Table.cast_at(night, 0, 2))
	assert_eq([landing.turn.name, night.blood, night.candles], [&"drink", 10, night.candles_full])


# Given a body whose lowest row is one step above the wire,
# when the god comes down,
# then the night is lost.
func test_a_body_past_the_wire_loses_the_night() -> void:
	var night := Table.descent(["Hvvvvvvvv", "gvvvvvvv"])
	night.body.drop = Board.LIMIT - 1 - night.body.lowest_row() - 1
	night.candles = 1
	night.land(Table.cast_at(night, 0, 2))
	assert_eq(night.outcome, Vigil.Outcome.TAKEN)


# Given eyes that hang only from what the chain burned,
# when the chain is over,
# then they fall, and they count as killed.
func test_what_hangs_from_the_dead_falls() -> void:
	var night := Table.descent(["rr.....H.", "v......v", "v........", "v......."])
	var cast := Table.cast_at(night, 2, 0)
	assert_gt(cast.total(), 3)
	assert_eq(Table.body_rows(cast.body), [".......H.", ".......v"] as Array[String])


# Given fifty dead eyes in this round,
# when the next group bursts,
# then it does so in a rage, which makes the chain longer, and the rage is used up.
func test_a_rage_makes_one_chain_longer() -> void:
	var night := Table.descent(CORNER, Magic.FIRE, 0)
	assert_eq(Table.cast_at(night, 2, 2).links(), 1)
	night.rage = DescentNight.RAGE
	var cast := Table.cast_at(night, 2, 2)
	assert_gt(cast.links(), 1)
	night.land(cast)
	assert_false(night.is_raging())


# Given every mark that exists,
# when the player has it in twenty different nights,
# then nothing breaks: each throw can be planned and landed.
func test_every_mark_can_be_played() -> void:
	for mark in Mark.all():
		var marks := Table.marks([mark])
		marks.lessons.fill(1000.0)
		for number in range(1, 21):
			var night := DescentNight.new(Chamber.of(number), marks, 5, Dice.new(number))
			while night.outcome == Vigil.Outcome.NONE and night.throws < 3:
				night.land(night.plan(0.6 + night.throws * 0.7))
	assert_engine_error_count(0)


# Given an evolution or a form,
# when its magic goes off at many places of a full body,
# then more dies than without it.
func test_forms_and_evolutions_kill_more() -> void:
	var weak: Array[StringName] = []
	for mark_name in Mark.all():
		var mark := Mark.named(mark_name)
		var hue: int = mark.needs.keys()[0] if mark.needs else mark.magic
		if hue != Magic.NONE and _killed_by(hue, [mark_name]) <= _killed_by(hue, []):
			weak.append(mark_name)
	assert_eq(weak, [] as Array[StringName])


func _killed_by(hue: int, owned: Array[StringName]) -> int:
	var marks := Table.marks(owned)
	marks.lessons.fill(1000.0)
	var night := DescentNight.new(Chamber.of(9), marks, 1, Dice.new(1))
	var killed := 0
	for row in range(4, night.body.lowest_row()):
		var cast := night.new_cast()
		var group := PackedInt32Array([Body.cell_at(row, 3), Body.cell_at(row, 4), Body.cell_at(row, 5)])
		Chain.new(night, cast).burst([Cast.Burst.new(hue, group)])
		killed += cast.killed + cast.wounds * 10
	return killed
