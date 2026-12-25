extends SceneTree
## Takes the store screenshots into build/screenshots/. How to run it: store/README.md.

const SIZES: Dictionary[String, Vector2i] = {
	"app_store_large": Vector2i(1320, 2868),
	"app_store_medium": Vector2i(1206, 2622),
	"google_play": Vector2i(1080, 1920),
}
## Time for a scene to load and start its animations.
const SETTLE_SECONDS := 1.5

## Each shot makes its scene. The number in the name is the order on the store page.
var shots: Dictionary[String, Callable] = {
	"1_battle": _battle.bind(5),
	"2_later_night": _battle.bind(9),
	"3_title": _title,
}


func _initialize() -> void:
	# The engine sets the window to its own size on the first frame.
	await process_frame
	# A window that hangs off the screen would get safe area margins.
	root.position = Vector2i.ZERO
	for size_name in SIZES:
		root.size = SIZES[size_name]
		var folder := "res://build/screenshots/%s" % size_name
		DirAccess.make_dir_recursive_absolute(folder)
		for shot in shots:
			await _take(shots[shot].call(), "%s/%s.png" % [folder, shot])
	quit()


func _title() -> Node:
	return load("res://game/main.tscn").instantiate()


## The same night and luck always give the same picture.
func _battle(night: int) -> Node:
	var battle: Battle = load("res://game/battle/battle.tscn").instantiate()
	battle.night = Night.new(night, Run.FIRST_CARDS, Dice.new(7))
	return battle


func _take(scene: Node, path: String) -> void:
	root.add_child(scene)
	await create_timer(SETTLE_SECONDS).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	# Apple refuses transparency.
	image.convert(Image.FORMAT_RGB8)
	image.save_png(path)
	scene.free()
