class_name Flesh
extends Node2D
## The meat between the eyes.

const PICTURE := preload("res://game/art/flesh.webp")
const PIECES := 24

## The middle of every eye that hangs in it.
var spots: PackedVector2Array:
	set(value):
		spots = value
		queue_redraw()


func _init() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	for layer: Array in [[74.0, Color("#0602028c")], [66.0, Color("#160506")]]:
		for spot in spots:
			draw_circle(spot, layer[0], layer[1], true, -1, true)
	for spot in spots:
		var circle := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in PIECES:
			var point := spot + Vector2.from_angle(TAU * i / PIECES) * 62
			circle.append(point)
			uvs.append(point / PICTURE.get_size())
		draw_colored_polygon(circle, Color(0.68, 0.6, 0.6), uvs, PICTURE)
	for spot in spots:
		draw_circle(spot, 53, Color("#0c0203cc"), true, -1, true)
