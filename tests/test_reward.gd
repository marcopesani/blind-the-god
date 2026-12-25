extends GutTest


# Given three offered cards,
# when the player touches the last one and takes it, with a second tap by mistake,
# then the result is that card, once.
func test_the_touched_card_is_taken() -> void:
	var reward: Reward = load("res://game/reward/reward.tscn").instantiate()
	reward.offer = [&"nail", &"door", &"fire"] as Array[StringName]
	reward.owned = Run.FIRST_CARDS
	add_child_autofree(reward)
	watch_signals(reward)
	reward.get_node("%Choices").get_child(2).pressed.emit()
	assert_string_contains(reward.get_node("%About").text, "You have 1 already")
	var take: Button = reward.get_node("%Take")
	take.pressed.emit()
	assert_true(take.disabled)
	await wait_for_signal(reward.finished, 2)
	assert_signal_emit_count(reward, "finished", 1)
	assert_eq(get_signal_parameters(reward, "finished"), [&"fire"])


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
