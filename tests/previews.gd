extends SceneTree
## Saves pictures of the previews of marks. See docs/previews.md.
##
##     godot --fixed-fps 30 -s tests/previews.gd -- FOLDER [mark...]
##
## Each mark gets one picture with four moments: before the throw and after it, without the mark and with it.

const SIZE := Vector2i(980, 770)
const SMALL := SIZE / 2
const MOMENTS := 4
## Seconds after everything is in its place, and after the throw, when nothing falls any more.
const LOOK := 0.9
const REST := 1.0


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var marks := words.slice(1) if words.size() > 1 else PackedStringArray(Mark.all())
	RenderingServer.render_loop_enabled = false      # only the moments are drawn, which needs --fixed-fps
	for mark in marks:
		_photograph(StringName(mark), words[0])
	while root.get_child_count():
		await process_frame
	quit()


func _photograph(mark: StringName, folder: String) -> void:
	var vision: Vision = load("res://game/descent/vision.tscn").instantiate()
	vision.mark = Mark.named(mark)
	vision.size = SIZE
	root.add_child(vision)
	vision.get_node("View").render_target_update_mode = SubViewport.UPDATE_DISABLED
	var strip := Image.create_empty(SMALL.x * MOMENTS, SMALL.y, false, Image.FORMAT_RGB8)
	for moment in range(0, MOMENTS, 2):
		await vision.waiting
		await create_timer(LOOK).timeout
		_take(vision, strip, moment)
		if vision.with:
			await vision.shown
			await create_timer(REST).timeout
		_take(vision, strip, moment + 1)
	strip.save_jpg(folder.path_join(mark + ".jpg"), 0.9)
	vision.free()


func _take(vision: Vision, strip: Image, moment: int) -> void:
	var view: SubViewport = vision.get_node("View")
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw()
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
	strip.blit_rect(picture, Rect2i(Vector2i.ZERO, SMALL), Vector2i(SMALL.x * moment, 0))
