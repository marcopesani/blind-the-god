extends GutTest


# Given a step of each kind,
# when it opens,
# then the first option can be taken, and what lies behind each door is told.
func test_every_step_can_be_taken() -> void:
	for step: StringName in [Descent.REWARD, Descent.SECOND_REWARD, Descent.ALTAR, Descent.PLUNGE, Descent.FATE,
			Descent.STIGMA, Descent.BARGAIN, Descent.DOORS]:
		var descent := Descent.new()
		descent.steps = [step]
		descent.options = [&"nail", &"glass"]
		if step == Descent.ALTAR:
			descent.options = [Descent.GIVE_FERVOR, Descent.TAKE_FERVOR]
		elif step == Descent.FATE:
			descent.options = [Descent.STAY, Descent.ASHES, Descent.PACT]
		elif step == Descent.DOORS:
			descent.options = [&"bone", &"feast"]
			descent.door_rewards = { &"bone": &"tool", &"feast": &"relic" }
		var choice := _open(descent)
		if step == Descent.DOORS:
			assert_eq(_tile(choice, 1).get_node("%Tag").text, "Reward: relic")
		choice.get_node("%Take").pressed.emit()
		await wait_for_signal(choice.finished, 2)
		assert_eq(get_signal_parameters(choice, "finished"), [descent.options[0]], step)


# Given four marks that lie still,
# when the player touches the last one and takes it,
# then the result is that mark, and it says which level it will have.
func test_the_touched_mark_is_taken() -> void:
	var descent := Descent.new()
	descent.marks.add(&"rain")
	descent.steps = [Descent.REWARD]
	descent.options = [&"nail", &"glass", &"wide", &"rain"]
	var choice := _open(descent)
	await wait_seconds(1)
	_touch(_tile(choice, 3))
	assert_eq(choice.get_node("%Tag").text, "Relic, level II")
	assert_eq(choice.get_node("%Take").text, "Take " + Content.mark(&"rain").title)
	_touch(choice.get_node("%Take"))
	_touch(choice.get_node("%Take"))
	await wait_for_signal(choice.finished, 2)
	assert_signal_emit_count(choice, "finished", 1)
	assert_eq(get_signal_parameters(choice, "finished"), [&"rain"])


# Given a chain that burns in the window,
# when the player touches another mark,
# then the window shows only that one, with its words and numbers.
func test_another_mark_can_be_touched_during_a_chain() -> void:
	var calm := Effects.calm
	Effects.calm = false
	var descent := Descent.new()
	descent.steps = [Descent.REWARD]
	descent.options = [&"last", &"web"]
	var choice := _open(descent)
	await wait_until(func() -> bool: return _vision(choice).get_node("View/Stage/Show").is_playing(), 5)
	_touch(_tile(choice, 1))
	await wait_process_frames(2)
	assert_eq(choice.get_node("%Window").get_child_count(), 1)
	assert_eq(_vision(choice).mark.name, &"web")
	assert_eq([choice.get_node("%Title").text, choice.get_node("%Without").text, choice.get_node("%With").text],
			["Web", "5 without it", "15 with it"])
	Effects.calm = calm


# Given the longest words and a full offer,
# when the screen is as short as phones get, or as wide as a tablet,
# then everything is on it, and the window does not change its size from one mark to the next.
func test_marks_fit_on_every_screen() -> void:
	for screen: Vector2 in [Vector2(1080, 1920), Vector2(1080, 2340), Vector2(1440, 1920)]:
		var descent := Descent.new()
		descent.steps = [Descent.SECOND_REWARD]
		descent.options = [&"depth", &"living", &"needle", &"patience"]
		var choice := _open(descent, screen)
		await wait_process_frames(2)
		var heights := {}
		for i in 4:
			_tile(choice, i).button_pressed = true
			await wait_process_frames(2)
			heights[choice.get_node("%Window").size.y] = true
			var column: Control = choice.get_node("SafeArea/Edge/Column")
			assert_true(Rect2(Vector2.ZERO, screen).encloses(column.get_global_rect()), "%s in %s" % [column.get_global_rect(), screen])
		assert_eq(heights.size(), 1, "%s in %s" % [heights.keys(), screen])


func _vision(choice: Choice) -> Vision:
	return choice.get_node("%Window").get_child(-1)


func _open(descent: Descent, screen := Vector2(1080, 1920)) -> Choice:
	var choice: Choice = load("res://game/descent/choice.tscn").instantiate()
	choice.descent = descent
	# A screen of its own, because the panel of the test runner takes the touches on the main one.
	var phone := SubViewport.new()
	phone.size = Vector2i(screen)
	phone.add_child(choice)
	add_child_autofree(phone)
	watch_signals(choice)
	return choice


func _tile(choice: Choice, index: int) -> Tile:
	return choice.get_node("%Choices").get_child(index)


## Through the viewport, so that anything that lies over the place gets it first.
func _touch(place: Control) -> void:
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = place.get_global_rect().get_center()
		event.pressed = is_down
		place.get_viewport().push_input(event, true)
