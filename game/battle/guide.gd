class_name Guide
extends Node2D
## Shows what the aimed throw would do: its way, a ring on every eye that it changes, and the result in words.

const FONT := preload("res://game/fonts/title.tres")
const BONE := Color("#f4ead0")
const HEART := Color("#ff5a44")
const HIT := Color("#ff9a5c")
const DOT_STEP := 42.0
const TEXT_SIZE := 52

var _night: Night
var _shot: Shot
var _mass: Mass
var _march := 0.0


## Shows nothing when there is no shot.
func show_plan(night: Night, shot: Shot, mass: Mass) -> void:
	if not shot and not _shot:
		return
	_night = night
	_shot = shot
	_mass = mass
	mass.frighten(shot.matched + shot.struck.keys() + shot.wounds.keys() + shot.slain + shot.fallen + shot.turned if shot else [])
	queue_redraw()


func _process(delta: float) -> void:
	_march = fmod(_march + delta * 150, DOT_STEP)


func _draw() -> void:
	if not _shot:
		return
	_draw_rings()
	_draw_way()
	_draw_forecast()


func _draw_rings() -> void:
	var rings: Dictionary[Eye, Color] = {}
	for eye in _shot.fallen:
		rings[eye] = Color(BONE, 0.7)
	for eye in _shot.matched:
		rings[eye] = Content.eye(eye.hue).glow
	for eye in _shot.turned:
		rings[eye] = Content.eye(Magic.ROT).glow
	for eye in _shot.struck:
		rings[eye] = _glow_of(_shot.struck[eye])
	for eye: Eye in _shot.wounds.keys() + _shot.slain:
		rings[eye] = HEART
	for eye in rings:
		draw_arc(_mass.place_of(eye), EyeView.RADIUS * (1.4 if eye.is_heart() else 1.04), 0, TAU, 40, rings[eye], 6, true)


func _draw_way() -> void:
	var colour := HIT if _shot.cell == Board.NOWHERE else BONE
	var skip := 110 + _march
	for i in range(1, _shot.points.size()):
		var from := Stage.at(_shot.points[i - 1])
		var to := Stage.at(_shot.points[i])
		var length := from.distance_to(to)
		while skip < length:
			var dot := from.move_toward(to, skip)
			draw_circle(dot, 9, Color(0, 0, 0, 0.6), true, -1, true)
			draw_circle(dot, 6, colour, true, -1, true)
			skip += DOT_STEP
		skip -= length
	if _shot.cell == Board.NOWHERE:
		return
	var end := Stage.at(_shot.points[-1])
	var eye := Content.card(_night.armed.name).eye if _night.armed else Content.eye(_night.loaded)
	draw_circle(end, 43, Color(0, 0, 0, 0.35), true, -1, true)
	for i in 12:
		draw_arc(end, 43, TAU * i / 12, TAU * (i + 0.6) / 12, 6, eye.glow, 6, true)


func _draw_forecast() -> void:
	var lines: Array[Array] = []
	for hue in _shot.groups:
		var magic := Magic.NAMES[hue]
		lines.append(["%s %s" % [Content.magic_title(hue, _night.power_of(magic)), _count_of(magic)], Content.eye(hue).glow])
	if _shot.fallen:
		lines.append(["%d fall" % _shot.fallen.size(), BONE])
	if _shot.slain:
		lines.append(["Heart dies", HEART])
	elif _shot.wounds:
		lines.append(["Heart hit", HEART])
	var lowest := Stage.WIRE - 80 - lines.size() * TEXT_SIZE
	var at := Vector2(Stage.WIDTH / 2, lowest)
	if _shot.points.size() > 1:
		var end := Stage.at(_shot.points[-1])
		at = Vector2(clampf(end.x, 170, Stage.WIDTH - 170), minf(lowest, end.y + 115))
	for line in lines:
		for outline: int in [14, 0]:
			var from := at - Vector2(300, 0)
			if outline:
				draw_string_outline(FONT, from, line[0], HORIZONTAL_ALIGNMENT_CENTER, 600, TEXT_SIZE, outline, Color("#140405"))
			else:
				draw_string(FONT, from, line[0], HORIZONTAL_ALIGNMENT_CENTER, 600, TEXT_SIZE, line[1])
		at.y += TEXT_SIZE


## How much this magic would do, in its own way.
func _count_of(magic: StringName) -> String:
	match magic:
		&"frost": return "+%d" % _shot.relit
		&"rot": return str(_shot.turned.size())
	return str(_shot.struck.values().count(magic))


func _glow_of(cause: StringName) -> Color:
	var hue := Magic.NAMES.find(cause)
	return HIT if hue < 0 else Content.eye(hue).glow
