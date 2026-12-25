extends SceneTree
## Takes the store screenshots into build/screenshots/. How to run it: store/README.md.

const SIZES: Dictionary[String, Vector2i] = {
	"app_store_large": Vector2i(1320, 2868),
	"app_store_medium": Vector2i(1206, 2622),
	"google_play": Vector2i(1080, 1920),
}
const SCENES: Dictionary[String, String] = {
	"1_title": "res://game/main.tscn",
}
## Time for a scene to load and start its animations.
const SETTLE_SECONDS := 1.5


func _initialize() -> void:
	# The engine sets the window to its own size on the first frame.
	await process_frame
	for size_name in SIZES:
		var folder := "res://build/screenshots/%s" % size_name
		DirAccess.make_dir_recursive_absolute(folder)
		root.size = SIZES[size_name]
		for shot in SCENES:
			change_scene_to_file(SCENES[shot])
			await create_timer(SETTLE_SECONDS).timeout
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			# Apple refuses transparency.
			image.convert(Image.FORMAT_RGB8)
			if image.get_size() != SIZES[size_name]:
				push_error("%s is %s, not %s" % [shot, image.get_size(), SIZES[size_name]])
				quit(1)
				return
			image.save_png("%s/%s.png" % [folder, shot])
	quit()
