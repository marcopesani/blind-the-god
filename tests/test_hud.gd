extends GutTest
## The header of both battles.

const SCREEN := Rect2(0, 0, 1080, 1920)


# Given the largest numbers and every move of the god,
# when the header shows them,
# then no part covers another one or the middle, where the god's eye is, and all are on the screen.
func test_the_header_holds_every_state() -> void:
	var climb := Night.new(88, Run.FIRST_CARDS, Dice.new(1))
	climb.score = 9999990
	var descent := DescentNight.new(Chamber.of(88), Marks.new(), 3, Dice.new(1))
	await _check("res://game/battle/battle.tscn", climb)
	await _check("res://game/descent/descent_battle.tscn", descent)


# Given the god's next move in the header,
# when the player taps its picture,
# then the hint tells what the move does and when, and nothing is thrown.
func test_a_tap_on_the_next_move_explains_it() -> void:
	var night := Night.new(4, Run.FIRST_CARDS, Dice.new(1))
	night.intent = &"drink"
	var battle := await _open("res://game/battle/battle.tscn", night)
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = (battle.get_node("%MoveDial") as Control).get_global_rect().get_center()
		event.pressed = is_down
		battle.get_viewport().push_input(event, true)
	assert_eq((battle.get_node("Hint") as Label).text, "After 5 throws it drinks half your blood.")
	assert_true(battle.can_act())


# Given every scene of the game,
# when the app is exported,
# then each control stays where it was placed. An export drops the place of a control that hangs from another
# control and does not say how it is laid out.
func test_every_placed_control_keeps_its_place_in_an_export() -> void:
	for path in _scenes_in("res://game"):
		var scene: PackedScene = load(path)
		var root: Node = autofree(scene.instantiate())
		var state := scene.get_state()
		for node in state.get_node_count():
			var names := range(state.get_node_property_count(node)).map(func(i: int) -> String: return state.get_node_property_name(node, i))
			var is_placed: bool = names.any(func(name: String) -> bool: return name.begins_with("offset_"))
			if is_placed and root.get_node(state.get_node_path(node)).get_parent() is Control:
				assert_has(names, "layout_mode", "%s %s" % [path, state.get_node_path(node)])


func _check(path: String, night: Vigil) -> void:
	night.candles_full = 12
	night.candles = 12
	var battle := await _open(path, night)
	var extra := [battle.get_node("%Rage")] if battle is DescentBattle else []
	for move: StringName in [&"grow", &"sew", &"drink", &"lunge", &"lean", &"barred"]:
		night.intent = move
		night.barred = int(move == &"barred")
		battle._refresh()
		await wait_process_frames(2)
		var parts: Array[Rect2] = [Rect2(430, 0, 180, 200)]
		for part: Control in [battle.get_node("%Night"), battle.get_node("%Tally"), battle.get_node("%Throws"), battle.get_node("%MoveDial"),
				battle.get_node("%Move"), battle.get_node("SafeArea/Hud/Pause")] + extra:
			parts.append(_seen(part))
		for i in parts.size():
			assert_true(SCREEN.encloses(parts[i]), "%s %s %d %s" % [path, move, i, parts[i]])
			for other in i:
				assert_false(parts[i].intersects(parts[other]), "%s %s %d %d" % [path, move, i, other])


## On a phone of its own, because the panel of the test runner takes the touches on the main screen.
func _open(path: String, night: Vigil) -> Battle:
	var phone := SubViewport.new()
	phone.size = SCREEN.size
	add_child_autofree(phone)
	var battle: Battle = load(path).instantiate()
	battle.night = night
	phone.add_child(battle)
	await wait_process_frames(2)
	return battle


## The place that the words of a label really take. Other parts fill their rectangle.
func _seen(part: Control) -> Rect2:
	var label := part as Label
	return Rect2(part.global_position, Vector2(label.get_minimum_size().x, part.size.y)) if label else part.get_global_rect()


func _scenes_in(folder: String) -> PackedStringArray:
	var scenes := PackedStringArray()
	for name in ResourceLoader.list_directory(folder):
		if name.ends_with("/"):
			scenes.append_array(_scenes_in(folder.path_join(name.trim_suffix("/"))))
		elif name.ends_with(".tscn"):
			scenes.append(folder.path_join(name))
	return scenes
