extends GutTest
## The battle of the descent, and the show of a chain.

const FAR := 20.0
## A night with long chains: many links, and marks that make every magic strong.
const LINKS := 30
const MARKS: Array[StringName] = [&"storm", &"inferno", &"avalanche", &"plague", &"glass", &"wide"]

var _battle: DescentBattle
var _results: Array


func after_each() -> void:
	Engine.time_scale = 1


# Given throws that set off chains of every length,
# when the show of each is over,
# then it has taken away and changed the same eyes as the rules, before the next body is shown.
func test_the_show_ends_with_the_body_of_the_rules() -> void:
	var night := _wild_night()
	await _open(night)
	var show: ChainShow = _battle.get_node("Stage/Show")
	var body: BodyView = _battle.get_node("Stage/Shaft/Body")
	var longest := 0
	for step in 6:
		var cast := night.plan(0.4 + step * 0.45)
		longest = maxi(longest, cast.links())
		body.show_body(night.body)
		show.play(cast)
		show.hurry()
		await wait_until(func() -> bool: return not show.is_playing(), FAR)
		var expected := range(cast.body.hue.size()).filter(func(cell: int) -> bool: return not cast.body.is_empty(cell))
		assert_eq(Array(body.alive()), expected)
		assert_true(expected.all(func(cell: int) -> bool: return body.hue_of(cell) == cast.body.hue[cell]))
		assert_eq(body._body.life, cast.body.life)
	assert_gt(longest, 5)


# Given the relic that stains,
# when an eye that did not burst is shown,
# then the eyes around it have its colour on the screen too.
func test_the_show_stains_the_eyes_of_the_rules() -> void:
	var night := Table.descent(["Hvvvvvvvv", "gvgvvvvv"], Magic.FIRE, 0, Table.marks([&"stain"]))
	await _open(night)
	var cast := Table.cast_at(night, 1, 2)
	var show: ChainShow = _battle.get_node("Stage/Show")
	var body: BodyView = _battle.get_node("Stage/Shaft/Body")
	show.play(cast)
	await wait_until(func() -> bool: return not show.is_playing(), FAR)
	assert_eq([body.hue_of(Body.cell_at(1, 0)), body.hue_of(Body.cell_at(1, 1))], [Magic.FIRE as int, Magic.FIRE as int])


# Given a wound that closes after a great throw,
# when the new body is shown,
# then every row starts at the place where it was, and what fell out comes down where it hung.
func test_a_closing_wound_moves_every_row_from_its_place() -> void:
	var night := Table.descent(["Hvvvvvvvv", "gggggggg", "r........", "r.......", "bbbbbbbbb", "yyyyyyyy"])
	await _open(night)
	var body: BodyView = _battle.get_node("Stage/Shaft/Body")
	var show: ChainShow = _battle.get_node("Stage/Show")
	var before := body.places_of([Body.cell_at(1, 3), Body.cell_at(4, 3)])
	var closing := night.body.close_wound(DescentNight.SPARSE)
	show.rain(closing.fallen)
	assert_eq(body.alive().size(), night.body.count())
	body.show_body(night.body, [], closing.rows)
	assert_almost_eq(body.place_of(Body.cell_at(1, 3)), before[0], Vector2.ONE)
	assert_almost_eq(body.place_of(Body.cell_at(2, 3)), before[1], Vector2.ONE)
	await wait_seconds(BodyView.SLIDE_SECONDS + 0.2)
	assert_almost_eq(body.place_of(Body.cell_at(2, 3)) - body.place_of(Body.cell_at(1, 3)),
			Vector2(-0.5, Board.ROW_HEIGHT) * Stage.EYE, Vector2.ONE)


# Given a later night in which the player has a golden eye, and then a rage too,
# when the player looks at the hint,
# then it says what the next throw can do. The rage comes first.
func test_the_hint_tells_the_power_of_the_next_throw() -> void:
	var night := _wild_night()
	await _open(night)
	assert_eq([night.is_golden(), night.is_raging()], [true, false])
	assert_string_contains(_battle.coach(), "every colour")
	night.rage = DescentNight.RAGE
	assert_string_contains(_battle.coach(), "Rage")


# Given a chain that burns,
# when the player throws again,
# then the throw waits, and leaves when the show is over. The one before it is already there to be saved, and the
# next eye is already in the claws.
func test_the_rules_are_done_before_the_show() -> void:
	var night := _wild_night()
	await _open(night)
	watch_signals(_battle)
	_battle.throw_at(PI / 2)
	await wait_for_signal(_battle.night_changed, FAR)
	var claws: Claws = _battle.get_node("Stage/Claws")
	assert_false(claws._is_empty)
	_battle.throw_at(PI / 2)
	assert_eq(night.throws, 1)
	assert_true(_battle._show.is_playing())
	await wait_until(func() -> bool: return not _battle._is_showing, FAR)
	await wait_for_signal(_battle.night_changed, FAR)
	assert_eq(night.throws, 2)


# Given a chain that burns,
# when the player touches the screen,
# then it is over sooner.
func test_a_touch_makes_the_show_faster() -> void:
	var slow := await _seconds_of_a_throw(false)
	assert_lt(await _seconds_of_a_throw(true), slow * 0.6)


# Given a finger that goes down while the eye flies,
# when it lets go while the chain burns,
# then the throw is not lost, and no aim stays without a finger.
func test_a_touch_that_ends_in_the_show_throws() -> void:
	var night := _wild_night()
	await _open(night)
	_battle.throw_at(PI / 2)
	_touch(true)
	await wait_for_signal(_battle.night_changed, FAR)
	_battle._aimed = 1
	_battle._has_hurried = true
	_touch(false)
	assert_false(_battle._aiming)
	await wait_until(func() -> bool: return night.throws == 2, FAR)
	assert_eq(night.throws, 2)


# Given a chain that burns,
# when the player only taps the screen,
# then nothing is thrown after it.
func test_a_short_tap_in_the_show_throws_nothing() -> void:
	var night := _wild_night()
	await _open(night)
	_battle.throw_at(PI / 2)
	await wait_for_signal(_battle.night_changed, FAR)
	await wait_process_frames(2)
	_touch(true)
	await wait_process_frames(2)
	_touch(false)
	await _until_over()
	await wait_seconds(0.5)
	assert_eq(night.throws, 1)


# Given a throw that kills all hearts,
# when its show has only started,
# then the header counts the hearts that the player sees.
func test_the_header_counts_the_hearts_on_the_screen() -> void:
	var night := _falling_night()
	await _open(night)
	_battle.throw_at(_angle_to(night, 1, 2))
	await wait_for_signal(_battle.night_changed, FAR)
	assert_eq([night.body.hearts().size(), _battle._tally()], [0, "4"])
	await wait_until(func() -> bool: return not _battle._is_showing, FAR)
	assert_eq(_battle._tally(), "0")


# Given a finger that stays still,
# when time passes,
# then the guide goes on moving, so it follows rows that slide.
func test_the_guide_follows_the_body_under_a_still_finger() -> void:
	await _open(Table.descent(["Hvvvvvvvv", "gggggggg"]))
	_touch(true)
	await wait_process_frames(3)
	var drawn := [0]
	_battle._guide.draw.connect(func() -> void: drawn[0] += 1)
	await wait_process_frames(10)
	assert_gt(drawn[0], 5)


# Given a golden eye,
# when the player aims it at a group of another colour,
# then the claws show the colour that will fly.
func test_a_golden_eye_shows_what_it_will_be() -> void:
	var night := Table.descent(["Hvvvvvvvv", "gggggggg"], Magic.FIRE)
	night.charge = DescentNight.GOLD
	await _open(night)
	assert_true(_battle._claws.is_golden)
	_battle._angle = PI / 2
	_battle._aiming = true
	await wait_process_frames(2)
	assert_eq(_battle._claws._loaded.face, Content.eye(night.plan(PI / 2).hue))
	assert_ne(_battle._claws._loaded.face, Content.eye(Magic.FIRE))


# Given a body with little left,
# when it all comes down,
# then the game says why.
func test_the_game_says_why_the_body_comes_down() -> void:
	var night := _falling_night()
	await _open(night)
	var said := _words()
	_battle.throw_at(_angle_to(night, 1, 2))
	await wait_until(func() -> bool: return _battle._hint.text != "", FAR)
	assert_has(said, "The body falls apart")
	assert_string_contains(_battle._hint.text, "So little was left")


# Given thin rows in the middle of the body,
# when a great throw closes the wound,
# then the game says so.
func test_the_game_names_a_closing_wound() -> void:
	var night := Table.descent(["Hvvvvvvvv", "gvgvgvgv", "b........", "b.......", "gvgvgvgvH", "yyyyyyyy", "yyyyyyyyy"], Magic.ACID)
	await _open(night)
	var said := _words()
	_battle.throw_at(PI / 2)
	await _until_over()
	assert_has(said, "The wound closes")
	assert_has(said, Content.eye(Magic.ACID).title)


# Given a god that sews,
# when its turn comes,
# then each eye that it sews shut has its own cue.
func test_each_sewn_eye_is_shown() -> void:
	var night := Table.descent(["Hvgvgvgvg", "gvgvgvgv", "vgvgvgvgv"], Magic.FIRE)
	night.candles = 1
	night.intent = &"sew"
	await _open(night)
	var sewn := []
	_battle.cued.connect(func(cue: Cue) -> void:
		if cue.name == &"sewn":
			sewn.append(cue.points[0]))
	_battle.throw_at(PI / 2)
	await _until_over()
	await wait_seconds(0.5)
	assert_eq(sewn.size(), DescentGod.STITCHES)


# Given a relic that throws a second eye,
# when the first throw has landed,
# then the second one is shown too.
func test_a_twin_flies_after_the_first_eye() -> void:
	var night := Table.descent(["ybybybyby", "HybyybyH", "ybybybyby", "rrr..rrr", "rrr...rrr"], Magic.FIRE, 0, Table.marks([&"twin"]))
	await _open(night)
	var totals := []
	_battle.cued.connect(func(cue: Cue) -> void:
		if cue.name == &"chain_fire":
			totals.append(cue.name))
	_battle.throw_at(_angle_to(night, 1, 5))
	await _until_over()
	assert_eq(totals.size(), 2)


# Given a night with one weak heart,
# when it dies,
# then the screen is over with a night that is won.
func test_a_won_night_ends_the_screen() -> void:
	var night := Table.descent(["....H"])
	night.body.life[4] = 1
	night.blood = Vigil.BLOOD_MAX
	night.arm(Table.give(night, &"nail"))
	await _open(night)
	_battle.throw_at(PI / 2)
	await wait_until(func() -> bool: return _results.size() > 0, FAR)
	assert_eq(night.outcome, Vigil.Outcome.CLEARED)


func _wild_night() -> DescentNight:
	var night := DescentNight.new(Chamber.of(23), Table.marks(MARKS + MARKS), LINKS, Dice.new(4))
	night.charge = DescentNight.MOST_CHARGE
	return night


## The next burst brings all of this body down, with its four hearts.
func _falling_night() -> DescentNight:
	var night := Table.descent(["HrrvHvvvv", "HrrvvvvH"], Magic.FIRE)
	night.size_at_start = 1000
	return night


func _angle_to(night: DescentNight, column: int, row: int) -> float:
	for step in 300:
		var angle := lerpf(Vigil.AIM_MARGIN, PI - Vigil.AIM_MARGIN, step / 299.0)
		if night.plan(angle).cell == Body.cell_at(row, column):
			return angle
	return NAN


func _open(night: DescentNight) -> void:
	_results = []
	_battle = load("res://game/descent/descent_battle.tscn").instantiate()
	_battle.night = night
	_battle.finished.connect(_results.append)
	add_child_autofree(_battle)
	await wait_seconds(0.2)


func _until_over() -> void:
	await wait_until(func() -> bool: return _battle._can_throw() or _results.size() > 0, FAR)


func _touch(is_down: bool) -> void:
	var touch := InputEventMouseButton.new()
	touch.button_index = MOUSE_BUTTON_LEFT
	touch.position = _battle.size / 2
	touch.global_position = touch.position
	touch.pressed = is_down
	get_viewport().push_input(touch, true)


## The words that jump out from now on.
func _words() -> Array[String]:
	var words: Array[String] = []
	_battle.cued.connect(func(cue: Cue) -> void:
		if cue.name == &"said":
			words.append(cue.text))
	return words


func _seconds_of_a_throw(with_touch: bool) -> float:
	await _open(_wild_night())
	_battle.throw_at(PI / 2)
	await wait_for_signal(_battle.night_changed, FAR)
	await wait_process_frames(2)
	var start := Time.get_ticks_msec()
	if with_touch:
		_touch(true)
	await _until_over()
	return (Time.get_ticks_msec() - start) / 1000.0
