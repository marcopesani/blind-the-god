extends GutTest
## What is taken away and what falls, checked over many nights. Nothing may vanish, appear or hang from nothing.

const NIGHTS := 40
const MOST_THROWS := 30


# Given nights of the descent with random marks and power,
# when random throws land,
# then every eye that is gone was killed or fell, no eye is counted twice, those that stay keep their colour,
# and nothing hangs loose.
func test_the_descent_loses_no_eye() -> void:
	var wrong: Array[String] = []
	var closings := 0
	for luck in NIGHTS:
		var night := _random_descent(luck)
		var dice := Dice.new(luck)
		while night.outcome == Vigil.Outcome.NONE and night.throws < MOST_THROWS:
			var place := "luck %d throw %d: " % [luck, night.throws]
			if night.deck.hand and night.deck.hand[0].kind == Card.SHOT and night.can_afford(night.deck.hand[0]):
				night.arm(night.deck.hand[0])
			var before := night.body
			var cast := night.plan(_good_angle(dice, func(angle: float) -> int: return night.peek(angle).total()))
			var after := cast.body.copy()
			var stuck := int(cast.is_stuck() and cast.cell != Body.NOWHERE)
			if before.count() + stuck != after.count() + cast.total() + cast.slain.size():
				wrong.append(place + "the chain does not add up")
			if after.loose() or after.lonely_hearts():
				wrong.append(place + "loose after the chain")
			var landing := night.land(cast)
			if landing.closing:
				closings += 1
				if not _is_same_but_closed(after, night.body, landing):
					wrong.append(place + "the wound closed wrongly")
			if night.body.loose() or night.body.lonely_hearts():
				wrong.append(place + "loose after the landing")
	assert_eq(wrong, [] as Array[String])
	assert_gt(closings, NIGHTS, "the wound has closed often enough to tell")


# Given nights of the climb with every kind of card,
# when random throws land,
# then every eye that is gone was matched, struck, slain or cut loose, only once, and nothing hangs loose.
func test_the_climb_loses_no_eye() -> void:
	var wrong: Array[String] = []
	for luck in NIGHTS:
		var dice := Dice.new(luck)
		var cards: Array[StringName] = []
		for i in Run.DECK:
			cards.append(Card.all()[dice.below(Card.all().size())])
		var night := Night.new(1 + luck % 20, cards, dice)
		for step in MOST_THROWS:
			if night.outcome != Vigil.Outcome.NONE:
				break
			if night.deck.hand and night.deck.hand[0].kind == Card.SHOT and night.can_afford(night.deck.hand[0]):
				night.arm(night.deck.hand[0])
			var shot := night.plan(_good_angle(dice, func(angle: float) -> int: return night.plan(angle).matched.size()))
			var before := night.board.eyes.values()
			var gone: Array[Eye] = shot.matched + shot.struck.keys() + shot.slain + shot.fallen
			night.land(shot)
			var left := night.board.eyes.values()
			if gone.any(func(eye: Eye) -> bool: return gone.count(eye) > 1) \
					or before.any(func(eye: Eye) -> bool: return (eye in gone) == (eye in left)) or night.board.loose_eyes():
				wrong.append("luck %d throw %d" % [luck, step])
	assert_eq(wrong, [] as Array[String])


# Given one thin row between full ones,
# when the wound closes,
# then nothing moves, because the rows below would have to go half an eye to the side.
func test_one_thin_row_stays() -> void:
	var rows: Array[String] = ["Hvvvvvvvv", "gggggggg", "r........", "bbbbbbbb", "yyyyyyyyy"]
	var body := Table.descent(rows).body
	assert_eq(body.close_wound(DescentNight.SPARSE).fallen.size(), 0)
	assert_eq(Table.body_rows(body), rows)


# Given three thin rows between full ones,
# when the wound closes,
# then two fall out, the fullest that can stay stays, and the eyes below keep their columns.
func test_thin_rows_fall_out_in_pairs() -> void:
	var body := Table.descent(["Hvvvvvvvv", "r.......", "r........", "rrr.....", "yyyyyyyyy", "bbbbbbbb"]).body
	var closing := body.close_wound(DescentNight.SPARSE)
	assert_eq(Table.body_rows(body), ["Hvvvvvvvv", "rrr.....", "yyyyyyyyy", "bbbbbbbb"] as Array[String])
	assert_eq(closing.rows, PackedInt32Array([0, 3, 4, 5]))
	assert_eq(closing.fallen, PackedInt32Array([Body.cell_at(1, 0), Body.cell_at(2, 0)]))


# Given a heart far below the rest that only a thin row touches,
# when the wound closes around it,
# then it dies as a heart does: the player gets its blood.
func test_a_heart_that_falls_with_the_wound_gives_blood() -> void:
	var night := Table.descent(["Hvvvvvvvv", "vvvvvvvv", "vvvvvvvvv", "vvvvvvvv", ".........", "........", ".........", "..H.....",
			"..r......"])
	night.blood = 0
	var cast := night.new_cast()
	cast.body = night.body.copy()
	cast.killed = DescentNight.WOUND
	night.land(cast)
	assert_eq(night.body.hearts().size(), 1)
	assert_eq(night.blood, DescentNight.BLOOD_FOR_KILLS + Vigil.HEART_BLOOD)


# Given a nail in the wall whose eye is dead,
# when a new eye stays there and loses its neighbour,
# then it falls like any other. An eye that only changes its colour stays nailed.
func test_an_old_nail_holds_no_new_eye() -> void:
	var night := Table.descent(["Hvvvvvvvv", "gvvvvvvv", "g........"], Magic.FIRE, 9, Table.marks([&"stain"]))
	var corner := Body.cell_at(2, 0)
	night.body.hook[corner] = 1
	night.body.hook[Body.cell_at(3, 0)] = 1
	var body := Table.cast_at(night, 0, 3).body
	assert_eq([body.hue[corner], body.hook[corner], body.hook[Body.cell_at(3, 0)]], [Magic.FIRE, 1, 0])


# Given a long body with a hole up to the top of the screen,
# when an eye flies out through it,
# then it stops beside something.
func test_an_eye_never_stops_in_the_air() -> void:
	var rows: Array[String] = ["Hvvvvvvvv"]
	for row in range(1, 20):
		rows.append("v......." if row % 2 else "v........")
	var night := Table.descent(rows)
	var cast := night.plan(PI / 2)
	assert_ne(cast.cell, Body.NOWHERE)
	assert_false(Array(night.body.around(cast.cell)).all(night.body.is_empty))


## The same eyes, only without those that fell, and each row an even number of rows higher. New eyes may have grown.
func _is_same_but_closed(before: Body, after: Body, landing: DescentNight.Landing) -> bool:
	var grown := landing.turn.grown.size() if landing.turn else 0
	var closing := landing.closing
	if before.count() - closing.fallen.size() != after.count() - grown:
		return false
	for now in closing.rows.size():
		var was := closing.rows[now]
		if (was - now) % 2:
			return false
		for cell in before.row(was):
			if cell not in closing.fallen and after.hue[Body.cell_at(now, Body.column_of(cell))] != before.hue[cell]:
				return false
	return true


func _random_descent(luck: int) -> DescentNight:
	var dice := Dice.new(luck)
	var number := 1 + dice.below(24)
	var names: Array[StringName] = []
	for i in dice.below(number + 1):
		names.append(Mark.all()[dice.below(Mark.all().size())])
	var marks := Table.marks(names)
	marks.lessons.fill(dice.below(number * 120))
	return DescentNight.new(Chamber.of(number), marks, 1 + dice.below(8), dice)


## The best of a few random angles, so that there are long chains too.
func _good_angle(dice: Dice, worth: Callable) -> float:
	var best := PI / 2
	var most := -1
	for i in 4:
		var angle := lerpf(Vigil.AIM_MARGIN, PI - Vigil.AIM_MARGIN, dice.roll())
		var gain: int = worth.call(angle)
		if gain > most:
			most = gain
			best = angle
	return best
