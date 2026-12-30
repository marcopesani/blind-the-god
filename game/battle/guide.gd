class_name Guide
extends Node2D
## Shows what the aimed throw would do: its way, and the result in words. The class that extends this one
## knows what the throw is, and marks what it hits.

const FONT := preload("res://game/fonts/title.tres")
const BONE := Color("#f4ead0")
const HEART := Color("#ff5a44")
const HIT := Color("#ff9a5c")
const DOT_STEP := 42.0
const TEXT_SIZE := 52

## Corners of the way, in the units of the rules. Without them, nothing is shown.
var _points: PackedVector2Array
## The eye that would stop at the end, or null for something else.
var _eye: EyeFace
## Pairs of words and their colour.
var _lines: Array[Array] = []
var _march := 0.0


func _process(delta: float) -> void:
	_march = fmod(_march + delta * 150, DOT_STEP)


func _draw() -> void:
	if _points:
		_draw_hits()
		_draw_way()
		_draw_words()


func _draw_hits() -> void:
	pass


func _show_way(points: PackedVector2Array, eye: EyeFace, lines: Array[Array]) -> void:
	_points = points
	_eye = eye
	_lines = lines
	queue_redraw()


func _hide_way() -> void:
	_points = []
	queue_redraw()


func _draw_way() -> void:
	var colour := HIT if not _eye else BONE
	var skip := 110 + _march
	for i in range(1, _points.size()):
		var from := Stage.at(_points[i - 1])
		var to := Stage.at(_points[i])
		var length := from.distance_to(to)
		while skip < length:
			var dot := from.move_toward(to, skip)
			draw_circle(dot, 9, Color(0, 0, 0, 0.6), true, -1, true)
			draw_circle(dot, 6, colour, true, -1, true)
			skip += DOT_STEP
		skip -= length
	if not _eye:
		return
	var end := Stage.at(_points[-1])
	draw_circle(end, 43, Color(0, 0, 0, 0.35), true, -1, true)
	for i in 12:
		draw_arc(end, 43, TAU * i / 12, TAU * (i + 0.6) / 12, 6, _eye.glow, 6, true)


func _draw_words() -> void:
	var lowest := Stage.WIRE - 80 - _lines.size() * TEXT_SIZE
	var at := Vector2(Stage.WIDTH / 2, lowest)
	if _points.size() > 1:
		var end := Stage.at(_points[-1])
		at = Vector2(clampf(end.x, 170, Stage.WIDTH - 170), minf(lowest, end.y + 115))
	for line in _lines:
		for outline: int in [14, 0]:
			var from := at - Vector2(300, 0)
			if outline:
				draw_string_outline(FONT, from, line[0], HORIZONTAL_ALIGNMENT_CENTER, 600, TEXT_SIZE, outline, Color("#140405"))
			else:
				draw_string(FONT, from, line[0], HORIZONTAL_ALIGNMENT_CENTER, 600, TEXT_SIZE, line[1])
		at.y += TEXT_SIZE
