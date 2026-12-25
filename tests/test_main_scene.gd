extends GutTest


# Given the title screen,
# when it opens,
# then its title and its button are inside the safe area.
func test_title_is_inside_the_safe_area() -> void:
	var title: Screen = add_child_autofree(load("res://game/title/title.tscn").instantiate())
	await wait_process_frames(2)
	var safe_area: SafeArea = title.get_node("SafeArea")
	assert_eq(safe_area.size, title.get_viewport_rect().size)
	for part in ["SafeArea/Title", "SafeArea/Buttons/Begin"]:
		assert_true(safe_area.get_global_rect().encloses(title.get_node(part).get_global_rect()), part)


# Given the game has just started,
# when the player presses Begin,
# then the title makes way for the first night.
func test_begin_opens_the_first_night() -> void:
	var main: Main = add_child_autofree(load(ProjectSettings.get_setting("application/run/main_scene")).instantiate())
	await wait_process_frames(2)
	main.find_child("Begin", true, false).pressed.emit()
	await wait_until(func() -> bool: return main.get_child(0) is Battle, 3)
	assert_eq((main.get_child(0) as Battle).night.number, 1)
