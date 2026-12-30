extends GutTest

const PATH := "user://test_main.save"
const DESCENT_PATH := "user://test_main_descent.save"


func before_each() -> void:
	for path in [PATH, DESCENT_PATH]:
		for ending in ["", ".new", ".old"]:
			if FileAccess.file_exists(path + ending):
				DirAccess.remove_absolute(path + ending)


# Given a player in the middle of a climb,
# when the title opens,
# then its title and its buttons are inside the safe area.
func test_title_is_inside_the_safe_area() -> void:
	var title: Title = load("res://game/title/title.tscn").instantiate()
	title.progress = Progress.new()
	title.progress.run.night = 8
	title.descent = Descent.new()
	add_child_autofree(title)
	await wait_process_frames(2)
	var safe_area: SafeArea = title.get_node("SafeArea")
	assert_eq(safe_area.size, title.get_viewport_rect().size)
	for part in ["SafeArea/Title", "SafeArea/Buttons/Begin", "SafeArea/Buttons/Descend", "SafeArea/Buttons/StartAgain", "SafeArea/Buttons/Settings"]:
		assert_true(safe_area.get_global_rect().encloses(title.get_node(part).get_global_rect()), part)


# Given the game has just started,
# when the player presses Begin,
# then the first night starts with the deck that the player has.
func test_begin_opens_the_first_night() -> void:
	var main := await _start_game()
	_press(main, "Begin")
	await _start_night(main)
	assert_eq((await _wait_for_battle(main)).night.number, 1)


# Given a night in which eyes were thrown,
# when the phone closes the game and it is opened again,
# then the player can go on with the same board.
func test_a_night_goes_on_after_the_phone_closed_the_game() -> void:
	var main := await _start_game()
	_press(main, "Begin")
	await _start_night(main)
	var night := (await _wait_for_battle(main)).night
	night.land(night.plan(1.2))
	night.land(night.plan(1.9))
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	main.queue_free()
	var again := await _start_game()
	assert_eq(_button(again, "Begin").text, "Climb on, night I")
	_press(again, "Begin")
	var restored := (await _wait_for_battle(again)).night
	assert_eq(Table.rows(restored), Table.rows(night))
	assert_eq(restored.candles, night.candles)


# Given a won night whose reward was not taken when the phone closed the game,
# when the game opens again and the player takes a card,
# then it is one of the same three, and night II waits with it in the deck.
func test_a_reward_waits_after_a_restart() -> void:
	var progress := Progress.new()
	progress.start_night(progress.run.cards)
	progress.night.outcome = Night.Outcome.CLEARED
	var offer := progress.offer()
	SaveFile.new(PATH).write(progress.to_data())
	var main := await _start_game()
	_press(main, "Begin")
	await wait_until(func() -> bool: return main.find_child("Reward", true, false) != null, 3)
	_press(main, "Take")
	await wait_until(func() -> bool: return main.find_child("DeckScreen", true, false) != null, 3)
	var saved := Progress.from_data(SaveFile.new(PATH).read())
	assert_eq(saved.run.night, 2)
	assert_has(offer, saved.run.fresh)
	assert_has(saved.run.deck, saved.run.fresh)


# Given a saved game with a won night and three of every card, so that none is left to offer,
# when the player goes on,
# then the next night waits with the same cards, and it can start.
func test_the_climb_goes_on_without_cards_to_offer() -> void:
	var progress := Progress.new()
	progress.run.night = 41
	for card in Card.all():
		while progress.run.cards.count(card) < Run.COPIES:
			progress.run.cards.append(card)
	progress.start_night(Run.FIRST_CARDS)
	progress.night.outcome = Night.Outcome.CLEARED
	SaveFile.new(PATH).write(progress.to_data())
	var main := await _start_game()
	_press(main, "Begin")
	await wait_until(func() -> bool: return main.find_child("DeckScreen", true, false) != null, 3)
	var saved := Progress.from_data(SaveFile.new(PATH).read()).run
	assert_eq([saved.night, saved.cards, saved.deck], [42, progress.run.cards, Run.FIRST_CARDS])
	if saved.night == 42:
		await _start_night(main)
		assert_eq((await _wait_for_battle(main)).night.number, 42)


# Given a climb at night V,
# when the player taps "Start again" once, and then a second time,
# then the first tap only asks, and the second brings back night I. The best score stays.
func test_start_again_asks_first() -> void:
	var progress := Progress.new()
	progress.run.night = 5
	progress.best = 900
	SaveFile.new(PATH).write(progress.to_data())
	var main := await _start_game()
	_press(main, "StartAgain")
	await wait_seconds(0.7)
	assert_true(main.get_child(0) is Title)
	_press(main, "StartAgain")
	await _start_night(main)
	assert_eq((await _wait_for_battle(main)).night.number, 1)
	assert_eq(SaveFile.new(PATH).read().best, 900)


# Given a night that is lost,
# when the battle ends and the player rises again,
# then "You were taken" comes first, and then the same night from its start.
func test_a_lost_night_is_played_again() -> void:
	var progress := Progress.new()
	progress.run.night = 2
	progress.start_night(progress.run.deck)
	progress.night.outcome = Night.Outcome.TAKEN
	SaveFile.new(PATH).write(progress.to_data())
	var main := await _start_game()
	_press(main, "Begin")
	await wait_until(func() -> bool: return main.get_child(0) is Taken, 3)
	assert_true(main.get_child(0) is Taken)
	_press(main, "Again")
	await _start_night(main)
	var night := (await _wait_for_battle(main)).night
	assert_eq([night.number, night.outcome], [2, Night.Outcome.NONE])


# Given a climb at night V,
# when the player descends, throws, and the phone closes the game,
# then the descent goes on with the same body, and the climb is still at night V.
func test_the_descent_and_the_climb_are_apart() -> void:
	var progress := Progress.new()
	progress.run.night = 5
	SaveFile.new(PATH).write(progress.to_data())
	var main := await _start_game()
	_press(main, "Descend")
	var night: DescentNight = (await _go_down(main)).night
	night.land(night.plan(1.2))
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	main.queue_free()
	var again := await _start_game()
	assert_eq([_button(again, "Begin").text, _button(again, "Descend").text], ["Climb on, night V", "Descend, night I"])
	_press(again, "Descend")
	var restored: DescentNight = (await _wait_for_battle(again)).night
	assert_eq([restored.body.hue, restored.throws], [night.body.hue, 1])


# Given a won night of the descent whose reward was not taken when the phone closed the game,
# when the player goes on and takes the first mark,
# then it is one of the same, and night II waits with it.
func test_a_mark_waits_after_a_restart() -> void:
	var descent := _descent_after(Vigil.Outcome.CLEARED)
	var mark := descent.options[0]
	var main := await _start_game()
	_press(main, "Descend")
	await wait_until(func() -> bool: return main.find_child("Choice", true, false) != null, 3)
	_press(main, "Take")
	await wait_until(func() -> bool: return main.find_child("Threshold", true, false) != null, 3)
	var saved := Descent.from_data(SaveFile.new(DESCENT_PATH).read())
	assert_eq([saved.number, saved.marks.level_of(mark)], [2, 1])


# Given a lost night of the descent,
# when the player goes on,
# then the same night waits with a word about the defeat.
func test_a_lost_night_of_the_descent_goes_on() -> void:
	_descent_after(Vigil.Outcome.TAKEN)
	var main := await _start_game()
	_press(main, "Descend")
	await wait_until(func() -> bool: return main.find_child("Threshold", true, false) != null, 3)
	assert_string_contains(main.find_child("News", true, false).text, "You were taken")
	assert_eq((await _go_down(main)).night.number, 1)


# Given a paused game,
# when a screen asks for the settings and the player goes back with the button of the phone,
# then the panel opens over that screen and leaves it as it was.
func test_settings_open_over_a_paused_screen() -> void:
	var main := await _start_game()
	var screen := main.get_child(0)
	get_tree().paused = true
	_press(main, "Settings")
	var panel: SettingsPanel = main.get_child(-1)
	assert_true(panel.can_process())
	main.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	get_tree().paused = false
	await wait_process_frames(2)
	assert_false(is_instance_valid(panel))
	assert_eq(main.get_child(0), screen)


# Given the closed eye, which is drawn over everything in a battle,
# when the deck is made on it, and when the settings open over the pause menu,
# then both are drawn in front.
func test_nothing_hides_the_deck_and_the_settings() -> void:
	var main := await _start_game()
	_press(main, "Begin")
	await wait_until(func() -> bool: return main.find_child("DeckScreen", true, false) != null, 3)
	assert_true(_is_in_front(main.find_child("DeckScreen", true, false), main.get_node("Lids")))
	await _start_night(main)
	var battle := await _wait_for_battle(main)
	battle.settings_wanted.emit()
	assert_true(_is_in_front(main.get_node("SettingsPanel"), battle.get_node("Pause")))


## Whether it is drawn later: on a higher layer, or on the same one and later in the tree.
func _is_in_front(front: CanvasItem, back: CanvasItem) -> bool:
	if _layer(front) == _layer(back):
		return front.is_greater_than(back)
	return _layer(front) > _layer(back)


func _layer(item: CanvasItem) -> int:
	var above := item.get_parent() as CanvasItem
	return item.z_index + (_layer(above) if above and item.z_as_relative else 0)


func _start_game() -> Main:
	var main: Main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	main.save_file = SaveFile.new(PATH)
	main.descent_file = SaveFile.new(DESCENT_PATH)
	main.settings_file = SaveFile.new(PATH + ".settings")
	add_child_autofree(main)
	await wait_until(func() -> bool: return main.get_child(0) is Title, 3)
	return main


## Writes a descent whose first night has just ended like this.
func _descent_after(outcome: Vigil.Outcome) -> Descent:
	var descent := Descent.new()
	descent.start_night()
	descent.night.outcome = outcome
	descent.end_night()
	SaveFile.new(DESCENT_PATH).write(descent.to_data())
	return descent


func _go_down(main: Main) -> Battle:
	await wait_until(func() -> bool: return main.find_child("Threshold", true, false) != null, 3)
	_press(main, "Enter")
	return await _wait_for_battle(main)


func _button(main: Main, button_name: String) -> Button:
	return main.find_child(button_name, true, false)


func _press(main: Main, button_name: String) -> void:
	_button(main, button_name).pressed.emit()


func _start_night(main: Main) -> void:
	await wait_until(func() -> bool: return main.find_child("DeckScreen", true, false) != null, 3)
	_press(main, "Start")


func _wait_for_battle(main: Main) -> Battle:
	await wait_until(func() -> bool: return main.get_child(0) is Battle, 3)
	return main.get_child(0)
