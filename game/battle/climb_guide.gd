class_name ClimbGuide
extends Guide
## The guide of the climb, with a ring on every eye that the throw changes.

var _night: Night
var _shot: Shot
var _mass: Mass


## Shows nothing when there is no shot. [param eye] is what the claws hold.
func show_plan(night: Night, shot: Shot, mass: Mass, eye: EyeFace) -> void:
	if not shot and not _shot:
		return
	_night = night
	_shot = shot
	_mass = mass
	if shot:
		_show_way(shot.points, eye if shot.cell != Board.NOWHERE else null, _forecast())
	else:
		_hide_way()
	mass.frighten(shot.matched + shot.struck.keys() + shot.wounds.keys() + shot.slain + shot.fallen + shot.turned if shot else [])


func _draw_hits() -> void:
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


func _forecast() -> Array[Array]:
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
	return lines


## How much this magic would do, in its own way.
func _count_of(magic: StringName) -> String:
	match magic:
		&"frost": return "+%d" % _shot.relit
		&"rot": return str(_shot.turned.size())
	return str(_shot.struck.values().count(magic))


func _glow_of(cause: StringName) -> Color:
	var hue := Magic.NAMES.find(cause)
	return HIT if hue < 0 else Content.eye(hue).glow
