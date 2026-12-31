extends GutTest
## The battle screen, played with real touches.

const FAR := 6.0

var _battle: Battle
var _results: Array


func after_each() -> void:
	get_tree().paused = false


# Given an eye in the air,
# when the player throws again,
# then the second throw does nothing.
func test_one_throw_at_a_time() -> void:
	var night := Table.night(["rrr"])
	await _open(night)
	_battle.throw_at(PI / 2)
	_battle.throw_at(1.0)
	await _until_landed()
	assert_eq(night.candles, Night.CANDLES - 1)


# Given a finger that aims,
# when it goes back below the wire before it lets go,
# then nothing is thrown.
func test_letting_go_below_the_wire_does_not_throw() -> void:
	await _open(Table.night(["rrr"]))
	_drag(_on_stage(Vector2(450, 700)), _on_stage(Vector2(450, Stage.WIRE + 40)))
	assert_true(_battle.can_act())
	_drag(_on_stage(Vector2(450, Stage.WIRE + 40)), _on_stage(Vector2(450, 700)))
	assert_false(_battle.can_act(), "and above the wire it is")


# Given the eye in the claws and the next one,
# when the player taps the next one,
# then they change places.
func test_a_tap_on_the_next_eye_swaps() -> void:
	var night := Table.night(["rrr"], Magic.FIRE)
	night.next = Magic.FROST
	await _open(night)
	_drag(_on_stage(Stage.NEXT), _on_stage(Stage.NEXT))
	assert_eq([night.loaded, night.next], [Magic.FROST, Magic.FIRE])


# Given a rite and enough blood for it,
# when its card is dropped over the board,
# then it works and hangs on the wire.
func test_a_card_dropped_over_the_board_is_played() -> void:
	var night := Table.night(["rrr"])
	var card := Table.give(night, &"fire")
	night.blood = card.cost
	await _open(night)
	_drag(_on_card(card), _on_stage(Vector2(450, 700)))
	assert_eq(night.power_of(&"fire"), 1)
	assert_eq(night.blood, 0)


# Given a card that the player cannot pay,
# when it is dropped over the board,
# then it stays in the hand.
func test_a_card_without_blood_for_it_stays() -> void:
	var night := Table.night(["rrr"])
	var card := Table.give(night, &"fire")
	night.blood = card.cost - 1
	await _open(night)
	_drag(_on_card(card), _on_stage(Vector2(450, 700)))
	assert_has(night.deck.hand, card)
	assert_eq(night.blood, card.cost - 1)


# Given a card in the hand,
# when it is dropped on the flask,
# then it burns and gives its blood.
func test_a_card_dropped_on_the_flask_burns() -> void:
	var night := Table.night(["rrr"])
	var card := Table.give(night, &"fire")
	night.blood = 0
	await _open(night)
	_drag(_on_card(card), _on_stage(Stage.FLASK))
	assert_does_not_have(night.deck.hand, card)
	assert_eq(night.blood, Night.BURN_BLOOD)


# Given an aimed card and enough blood for it,
# when it is dropped over the board,
# then it flies and is paid when it lands. Dropped back on the hand, it is not used.
func test_an_aimed_card_is_thrown_where_it_is_dropped() -> void:
	var night := Table.night(["rrr"])
	var card := Table.give(night, &"nail")
	night.blood = card.cost
	await _open(night)
	_drag(_on_card(card), _on_stage(Vector2(450, 700)), _on_card(card))
	assert_null(night.armed)
	assert_true(_battle.can_act())
	_drag(_on_card(card), _on_stage(Vector2(450, 700)))
	await _until_landed()
	assert_eq(night.blood, 0)
	assert_does_not_have(night.deck.hand, card)


# Given the last candle,
# when a throw ends the turn,
# then the player waits for the god, and after it the screen shows the same eyes as the rules.
func test_the_screen_follows_the_turn_of_the_god() -> void:
	var night := Night.new(5, Run.FIRST_CARDS, Dice.new(3))
	night.candles = 1
	await _open(night)
	var before := night.candles
	_battle.throw_at(PI / 2)
	await _until_landed()
	assert_gt(night.candles, before, "the god has moved")
	_battle.throw_at(PI / 2)
	assert_true(_battle.can_act(), "no throw while it moves")
	var mass: Mass = _battle.get_node("Stage/Mass")
	var eyes: Array = night.board.eyes.values()
	await wait_until(func() -> bool: return mass.get_node("Eyes").get_child_count() == eyes.size(), FAR)
	assert_true(eyes.all(mass.has_view))
	await wait_seconds(0.5)
	assert_almost_eq(mass.position.y, night.board.drop * Board.ROW_HEIGHT * Stage.EYE, 0.5)


# Given an aimed card that flies,
# when the player pulls the same card back into the hand,
# then it is too late: it is paid for when it lands.
func test_a_card_that_flies_cannot_be_taken_back() -> void:
	var night := Table.night(["rrr"])
	var card := Table.give(night, &"nail")
	night.blood = card.cost
	await _open(night)
	_drag(_on_card(card), _on_stage(Vector2(450, 700)))
	_drag(_on_card(card), _on_card(card) - Vector2(0, Battle.TAP * 1.5))
	await _until_landed()
	assert_eq(night.blood, 0)
	assert_does_not_have(night.deck.hand, card)


# Given a rite that makes cards cheaper and one that adds a candle,
# when an aimed card on the last candle lands,
# then both send their light to what they changed.
func test_rites_that_helped_shine() -> void:
	var night := Table.night(["rrr", "...H"])
	var card := Table.give(night, &"mirror")
	for rite: StringName in [&"needle", &"tallow"]:
		night.boons[rite] = 1
	night.blood = night.price(card)
	night.candles = 1
	await _open(night)
	var lights: Array[Vector2] = []
	_battle.cued.connect(func(cue: Cue) -> void:
		if cue.name == &"flare":
			lights.append(cue.targets[0]))
	_drag(_on_card(card), _on_stage(Vector2(450, 700)))
	await _until_landed()
	assert_eq(lights, [Stage.FLASK, Candles.flame_of(night.candles_full - 1)] as Array[Vector2])


# Given a card that rises when it is touched,
# when the finger carries it over the board,
# then the card itself goes back into the hand and leaves the claws free. Over the hand it is up again.
func test_a_card_over_the_board_does_not_hide_the_claws() -> void:
	var night := Table.night(["rrr"])
	var card := Table.give(night, &"mirror")
	night.blood = card.cost
	await _open(night)
	var hand: Hand = _battle.get_node("SafeArea/Hand")
	var view := hand.get_views()[night.deck.hand.find(card)]
	var from := _on_card(card)
	_touch(from, true)
	await wait_seconds(0.3)
	var raised := view.position.y
	_move(_on_stage(Vector2(450, 700)))
	await wait_seconds(0.3)
	assert_gt(view.get_global_rect().position.y, _on_stage(Vector2(0, Stage.ALTAR)).y)
	_move(from)
	await wait_seconds(0.3)
	assert_almost_eq(view.position.y, raised, 1.0)


# Given a night with only a heart that is almost dead,
# when it is torn out,
# then the night is won and the screen is over.
func test_a_won_night_ends_the_screen() -> void:
	var night := Table.night(["....H"])
	night.board.eyes.values()[0].life = 1
	var card := Table.give(night, &"nail")
	night.blood = card.cost
	await _open(night)
	var heart := Stage.at(Vector2(4.5, 0.5))
	_drag(_on_card(card), _on_stage(heart))
	await wait_until(func() -> bool: return _results.size() > 0, FAR)
	assert_eq(night.outcome, Night.Outcome.CLEARED)
	assert_eq(_results.size(), 1)


# Given a later night with two candles left,
# when a throw puts one of them out,
# then the hint warns of what comes after the next throw.
func test_the_last_candle_warns_of_the_move() -> void:
	var night := Table.night(["rrr", "...H"])
	night.number = 9
	night.intent = &"sew"
	night.candles = 2
	await _open(night)
	_battle.throw_at(PI / 2)
	await _until_landed()
	assert_eq((_battle.get_node("Hint") as Label).text, "After this throw it sews five eyes shut.")


# Given a night that is not over,
# when the player pauses and leaves,
# then the game waits, and then the screen is over with a night that can go on.
func test_leaving_keeps_the_night_open() -> void:
	var night := Table.night(["rrr"])
	await _open(night)
	_battle.find_child("Hud").get_node("Pause").pressed.emit()
	assert_true(get_tree().paused)
	_battle.get_node("Pause").find_child("Leave", true, false).pressed.emit()
	assert_false(get_tree().paused)
	assert_eq(_results.size(), 1)
	assert_eq(night.outcome, Night.Outcome.NONE)


func _open(night: Night) -> void:
	_results = []
	_battle = load("res://game/battle/battle.tscn").instantiate()
	_battle.night = night
	_battle.finished.connect(_results.append)
	add_child_autofree(_battle)
	await wait_seconds(0.4)


func _until_landed() -> void:
	await wait_until(_battle.can_act, FAR)


func _on_stage(point: Vector2) -> Vector2:
	return (_battle.get_node("Stage") as Stage).to_canvas(point)


func _on_card(card: Card) -> Vector2:
	var hand: Hand = _battle.get_node("SafeArea/Hand")
	for view in hand.get_views():
		if view.card == card:
			return view.get_global_transform() * Vector2(CardView.SIZE.x / 2, 120)
	return Vector2.INF


## One finger goes down at the first place, through the others, and up at the last.
func _drag(from: Vector2, to: Vector2, back := Vector2.INF) -> void:
	_touch(from, true)
	var last := from
	for place: Vector2 in [to, back]:
		if place.is_finite():
			_move(place)
			last = place
	_touch(last, false)


func _move(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	event.global_position = to
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(event, true)


func _touch(at: Vector2, is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = is_down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if is_down else 0
	get_viewport().push_input(event, true)
