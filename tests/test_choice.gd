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
			assert_eq(_tablet(choice, 1).get_node("%Tag").text, "Reward: relic")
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
	var last := _tablet(choice, 3)
	assert_eq(last.get_node("%Tag").text, "Relic, level II")
	_touch(last)
	_touch(choice.get_node("%Take"))
	_touch(choice.get_node("%Take"))
	await wait_for_signal(choice.finished, 2)
	assert_signal_emit_count(choice, "finished", 1)
	assert_eq(get_signal_parameters(choice, "finished"), [&"rain"])


func _open(descent: Descent) -> Choice:
	var choice: Choice = load("res://game/descent/choice.tscn").instantiate()
	choice.descent = descent
	# A screen of its own, because the panel of the test runner takes the touches on the main one.
	var phone := SubViewport.new()
	phone.size = Vector2i(1080, 1920)
	phone.add_child(choice)
	add_child_autofree(phone)
	watch_signals(choice)
	return choice


func _tablet(choice: Choice, index: int) -> Tablet:
	return choice.get_node("%Choices").get_child(index)


## Through the viewport, so that anything that lies over the place gets it first.
func _touch(place: Control) -> void:
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = place.get_global_rect().get_center()
		event.pressed = is_down
		place.get_viewport().push_input(event, true)
