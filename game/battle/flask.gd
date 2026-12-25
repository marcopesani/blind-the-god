class_name Flask
extends Node2D
## All the blood that the player has.

const PICTURE := preload("res://game/art/flask.webp")
const SIZE := Vector2(126, 182)
const BELLY := 52.0
const PIECES := 24
## How high the waves of the blood are.
const WAVE := 2.5
const BRIGHT := Color("#f0412f")
const DARK := Color("#4d060a")

var _level := 0.0
var _age := 0.0

@onready var _number: Label = $Number


func _ready() -> void:
	position = Vector2(Stage.FLASK.x, Stage.STONE - SIZE.y * 0.514)


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func fill(blood: int, slowly := true) -> void:
	_number.text = str(blood)
	var level := minf(1, blood / float(Night.BLOOD_MAX))
	if slowly:
		create_tween().tween_method(_set_level, _level, level, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_set_level(level)


## True where a card burns when it is dropped.
func is_under(point: Vector2) -> bool:
	return point.distance_to(position) < Stage.EYE


func _set_level(level: float) -> void:
	_level = level


func _draw() -> void:
	draw_circle(Vector2.ZERO, BELLY, Color("#0e0606c8"), true, -1, true)
	if _level > 0.01:
		_draw_blood()
	draw_texture_rect(PICTURE, Rect2(-SIZE.x / 2, -SIZE.y * 0.486, SIZE.x, SIZE.y), false)


## Columns from the moving surface down to the round bottom.
func _draw_blood() -> void:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var corners := PackedInt32Array()
	for i in PIECES + 1:
		var x := lerpf(-BELLY, BELLY, i / float(PIECES))
		var bottom := sqrt(BELLY * BELLY - x * x)
		var surface := BELLY * (1 - 2 * _level) + sin(x * 0.07 + _age * 2.4) * WAVE
		for y: float in [clampf(surface, -bottom, bottom), bottom]:
			points.append(Vector2(x, y))
			colours.append(BRIGHT.lerp(DARK, y / BELLY / 2 + 0.5))
		if i:
			corners.append_array([i * 2 - 2, i * 2 - 1, i * 2, i * 2 - 1, i * 2, i * 2 + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), corners, points, colours)
