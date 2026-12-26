extends GutTest


# Given three offered cards,
# when they lie still and the player touches the last one and takes it, with a second tap by mistake,
# then the result is that card, once.
func test_the_touched_card_is_taken() -> void:
	var reward: Reward = load("res://game/reward/reward.tscn").instantiate()
	reward.offer = [&"nail", &"door", &"fire"] as Array[StringName]
	reward.owned = Run.FIRST_CARDS
	# A screen of its own, because the panel of the test runner takes the touches on the main one.
	var phone := SubViewport.new()
	phone.size = Vector2i(1080, 1920)
	phone.add_child(reward)
	add_child_autofree(phone)
	watch_signals(reward)
	var last: Button = reward.get_node("%Choices").get_child(2)
	await wait_until(func() -> bool: return last.get_child(0).position.y == 0, 2)
	_touch(last)
	assert_string_contains(reward.get_node("%About").text, "You have 1 already")
	var take: Button = reward.get_node("%Take")
	take.pressed.emit()
	assert_true(take.disabled)
	await wait_for_signal(reward.finished, 2)
	assert_signal_emit_count(reward, "finished", 1)
	assert_eq(get_signal_parameters(reward, "finished"), [&"fire"])


# Given only one or two cards left to offer,
# when the player takes the one that is already chosen,
# then the result is one of them.
func test_fewer_than_three_cards_can_be_offered() -> void:
	for offer: Array[StringName] in [[&"nail"] as Array[StringName], [&"nail", &"door"] as Array[StringName]]:
		var reward: Reward = load("res://game/reward/reward.tscn").instantiate()
		reward.offer = offer
		add_child_autofree(reward)
		watch_signals(reward)
		reward.get_node("%Take").pressed.emit()
		await wait_for_signal(reward.finished, 2)
		assert_has(offer, get_signal_parameters(reward, "finished")[0])


# Given every card,
# when its figure is drawn,
# then it shows a number that changes, or eyes that are reached only with the card.
func test_every_card_shows_what_it_does() -> void:
	var idle: Array[StringName] = []
	for card_name in Card.all():
		var face := Content.card(card_name)
		var card := Card.named(card_name)
		if face.counted:
			if face.before == face.after:
				idle.append(card_name)
		elif card.kind == Card.SHOT:
			if CardFigure.reached(card, 0).is_empty():
				idle.append(card_name)
		elif CardFigure.reached(card, 1).size() <= CardFigure.reached(card, 0).size():
			idle.append(card_name)
	assert_eq(idle, [] as Array[StringName])


## Through the viewport, so that anything that lies over the place gets it first.
func _touch(place: Control) -> void:
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = place.get_global_rect().get_center()
		event.pressed = is_down
		place.get_viewport().push_input(event, true)
