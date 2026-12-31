class_name TrialGuide
extends Guide
## Shows in a [Vision] what the throw will do. A gold ring is around everything that dies only because of the mark,
## and a thin one around what dies anyway.

const GOLD := Color("#ffd98a")
const PALE := Color("#e6dcc3", 0.5)

## The middles of the rings, on the stage.
var gold: PackedVector2Array
var pale: PackedVector2Array


func show_trial(points: PackedVector2Array, eye: EyeFace, only_mark: PackedVector2Array, anyway: PackedVector2Array) -> void:
	gold = only_mark
	pale = anyway
	_show_way(points if points.size() > 1 else PackedVector2Array(), eye, [])


## The throw is on its way. The rings stay.
func hide_way() -> void:
	_hide_way()


func _draw() -> void:
	super()
	for at in pale:
		draw_arc(at, EyeView.RADIUS, 0, TAU, 40, PALE, 4, true)
	for at in gold:
		draw_circle(at, EyeView.RADIUS, Color(GOLD, 0.15), true, -1, true)
		draw_arc(at, EyeView.RADIUS, 0, TAU, 40, GOLD, 10, true)
