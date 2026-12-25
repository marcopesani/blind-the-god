class_name Flesh
extends Node2D
## The meat between the eyes.

const PICTURE := preload("res://game/art/flesh.webp")
const PIECES := 32

## The middle of every eye that hangs in it.
var spots: PackedVector2Array:
	set(value):
		spots = value
		queue_redraw()


func _init() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	_draw_discs(74, Color("#0602028c"))
	_draw_discs(66, Color("#160506"))
	_draw_discs(62, Color(0.68, 0.6, 0.6), PICTURE)
	_draw_discs(53, Color("#0c0203cc"))


## One disc around every spot, all in one piece of work for the phone.
func _draw_discs(radius: float, colour: Color, picture: Texture2D = null) -> void:
	var points := PackedVector2Array()
	var corners := PackedInt32Array()
	for spot in spots:
		var middle := points.size()
		points.append(spot)
		for i in PIECES:
			points.append(spot + Vector2.from_angle(TAU * i / PIECES) * radius)
			corners.append_array([middle, middle + 1 + i, middle + 1 + (i + 1) % PIECES])
	if points.is_empty():
		return
	var colours := PackedColorArray()
	colours.resize(points.size())
	colours.fill(colour)
	var uvs := PackedVector2Array()
	if picture:
		uvs = Transform2D.IDENTITY.scaled(Vector2.ONE / picture.get_size()) * points
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), corners, points, colours, uvs, [], [],
			picture.get_rid() if picture else RID())
