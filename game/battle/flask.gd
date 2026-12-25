class_name Flask
extends Node2D
## All the blood that the player has.

const PICTURE := preload("res://game/art/flask.webp")
const SIZE := Vector2(126, 182)
const BELLY := 52.0
const PIECES := 24

var _level := 0.0

@onready var _number: Label = $Number


func _ready() -> void:
	position = Vector2(Stage.FLASK.x, Stage.STONE - SIZE.y * 0.514)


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
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, BELLY, Color("#0e0606c8"), true, -1, true)
	var half := acos(clampf(1 - 2 * _level, -1, 1))      # of the angle that the blood covers, from the bottom
	if half > 0.05:
		var blood := PackedVector2Array()
		var colours := PackedColorArray()
		for i in PIECES + 1:
			var way := Vector2.from_angle(PI / 2 + lerpf(-half, half, i / float(PIECES)))
			blood.append(way * BELLY)
			colours.append(Color("#f0412f").lerp(Color("#4d060a"), way.y / 2 + 0.5))
		if half > PI - 0.01:
			blood.remove_at(PIECES)
			colours.remove_at(PIECES)
		draw_polygon(blood, colours)
	draw_texture_rect(PICTURE, Rect2(-SIZE.x / 2, -SIZE.y * 0.486, SIZE.x, SIZE.y), false)
