class_name Eyelid
extends Node2D
## The upper lid and the shine of an eye, or the stitches that keep it shut.

const LIDS := preload("res://game/art/lids.webp")
const GLOSS := preload("res://game/art/gloss.webp")
## What [method _draw_lid] gives at [constant RESTING], as one picture. Most lids rest, and a picture is
## much less work for a phone than shapes and lines.
const RESTING_LID := preload("res://game/art/lid_resting.webp")
const RESTING_LID_HALF := 52.0
const RADIUS := EyeView.RADIUS
const PIECES := 12
const RESTING := 0.125

var is_sewn := false:
	set(value):
		is_sewn = value
		queue_redraw()
## Colour that a sewn eye weeps.
var tears: Color
## 0 is wide open, 1 is shut.
var shut := RESTING:
	set(value):
		shut = value
		queue_redraw()


func blink() -> void:
	if is_sewn:
		return
	var tween := create_tween()
	tween.tween_property(self, ^"shut", 1.0, 0.09)
	tween.tween_property(self, ^"shut", RESTING, 0.11)


func _draw() -> void:
	if is_sewn:
		_draw_stitches()
	elif shut == RESTING:
		draw_texture_rect(RESTING_LID, Rect2(-RESTING_LID_HALF, -RESTING_LID_HALF, RESTING_LID_HALF * 2, RESTING_LID_HALF * 2), false)
	else:
		_draw_lid()


func _draw_lid() -> void:
	draw_texture_rect(GLOSS, Rect2(-RADIUS, -RADIUS, RADIUS * 2, RADIUS * 2), false)
	var edge := PackedVector2Array()
	for i in PIECES + 1:
		var x := lerpf(1, -1, i / float(PIECES))
		edge.append(Vector2(x * 1.04, (2 * shut - 1) * (1 - x * x)) * RADIUS)
	var lid := edge.duplicate()
	for i in range(1, PIECES):
		lid.append(Vector2.from_angle(PI + PI * i / PIECES) * RADIUS * 1.04)
	if shut > 0.02:
		var uvs := PackedVector2Array()
		for point in lid:
			uvs.append((point / (RADIUS * 1.05) + Vector2.ONE) / 2 * Vector2(0.5, 1))
		draw_colored_polygon(lid, Color.WHITE, uvs, LIDS)
	draw_polyline(edge, Color("#1a0606"), RADIUS * 0.12, true)
	draw_polyline(edge, Color(0.8, 0.5, 0.42, 0.7), RADIUS * 0.035, true)


func _draw_stitches() -> void:
	var half := RADIUS * 1.05
	draw_texture_rect_region(LIDS, Rect2(-half, -half, half * 2, half * 2), Rect2(200, 0, 200, 200))
	for tear: Vector3 in [Vector3(-0.4, 0.3, 0.4), Vector3(0.02, 0.36, 0.6), Vector3(0.42, 0.3, 0.34)]:
		var from := Vector2(tear.x, tear.y) * RADIUS
		var to := from + Vector2(0, tear.z * RADIUS)
		for stroke: Array in [[Color("#1a0606"), 9.4], [tears, 6.1]]:
			draw_line(from, to, stroke[0], stroke[1], true)
			draw_circle(to, stroke[1] / 2, stroke[0], true, -1, true)
