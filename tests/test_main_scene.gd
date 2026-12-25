extends GutTest


# Given the project settings,
# when the game's main scene starts,
# then it loads and its content fills the screen inside the safe area.
func test_main_scene_starts_inside_the_safe_area() -> void:
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var main: Control = add_child_autofree(scene.instantiate())
	await wait_process_frames(2)
	var safe_area: SafeArea = main.get_node("SafeArea")
	assert_eq(safe_area.size, main.get_viewport_rect().size)
	assert_true(safe_area.get_global_rect().encloses(main.get_node("SafeArea/Title").get_global_rect()))
