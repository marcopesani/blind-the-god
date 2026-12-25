extends GutTest


# Given nine cards after a reward, with the new one in the deck,
# when the screen opens,
# then the night cannot start, until one card is left out. The result is what stayed in.
func test_one_card_must_be_left_out() -> void:
	var run := Run.new()
	run.cards.append(&"door")
	run.deck.append(&"door")
	run.fresh = &"door"
	var screen := _open(run)
	assert_true(_start(screen).disabled)
	assert_eq(_count(screen), "Tap 1 card to leave out")
	_tap(screen, &"nail")
	assert_false(_start(screen).disabled)
	watch_signals(screen)
	_start(screen).pressed.emit()
	var deck: Array[StringName] = get_signal_parameters(screen, "finished")[0]
	assert_true(run.can_use(deck))
	assert_eq([deck.count(&"nail"), deck.count(&"door")], [1, 1])


# Given eight chosen cards out of more, with two of three nails among them,
# when the screen opens,
# then only those are in, and taking one out asks for another.
func test_the_last_deck_is_still_chosen() -> void:
	var run := Run.new()
	run.cards.append_array([&"nail", &"void"] as Array[StringName])
	var screen := _open(run)
	assert_eq(_names_in(screen).size(), 8)
	assert_eq(_names_in(screen).count(&"nail"), 2)
	assert_does_not_have(_names_in(screen), &"void")
	_tap(screen, &"fire")
	assert_eq(_count(screen), "Tap 1 card to put in")
	assert_true(_start(screen).disabled)


# Given 40 cards on a small phone,
# when the screen opens,
# then the start button is still on the screen.
func test_many_cards_leave_room_for_the_button() -> void:
	var run := Run.new()
	for i in 4:
		run.cards.append_array(Run.FIRST_CARDS)
	var screen := _open(run)
	await wait_process_frames(2)
	assert_true(screen.get_global_rect().encloses(_start(screen).get_global_rect()))


func _open(run: Run) -> DeckScreen:
	var screen: DeckScreen = load("res://game/deck/deck_screen.tscn").instantiate()
	screen.run = run
	return add_child_autofree(screen)


func _start(screen: DeckScreen) -> Button:
	return screen.get_node("%Start")


func _count(screen: DeckScreen) -> String:
	return screen.get_node("%Count").text


func _tap(screen: DeckScreen, card_name: StringName) -> void:
	for tile: CardTile in screen.get_node("%Tiles").get_children():
		if tile.card.name == card_name:
			tile.button_pressed = not tile.button_pressed
			tile.pressed.emit()
			return


func _names_in(screen: DeckScreen) -> Array[StringName]:
	var names: Array[StringName] = []
	for tile: CardTile in screen.get_node("%Tiles").get_children():
		if tile.button_pressed:
			names.append(tile.card.name)
	return names
