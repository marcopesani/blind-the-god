class_name GodView
extends Node2D
## The painted god. Its origin is the middle of its eye. It looks around, blinks, feels pain and weeps blood.

const FACE_OPEN := preload("res://game/art/god.webp")
const FACE_SHUT := preload("res://game/art/godshut.webp")
const IRIS_SCALE := 0.311
## How far the iris moves, and how far away a thing must be for that.
const GAZE := 36.0
const GAZE_REACH := 160.0
## The eye hole: half its width, and how far its upper edge and the shut lid bend.
const HOLE := 177.0
const LID_OPEN := -178.0
const LID_SHUT := 181.0
const LID_PIECES := 16
const BLINK_EVERY := 7.3
const BLINK_SECONDS := 0.3
const PAIN_LOSS := 0.8
## How much of the eye the lid covers in a second when the god dies.
const SHUTTING := 3.0

## What it looks at, in stage units.
var look_at_point := Board.CANNON * Stage.EYE

var _time := 0.0
var _pain := 0.0
var _is_shut := false
## How open the eye is, from 0 to 1.
var _open := -1.0

@onready var _iris: Sprite2D = $Iris
@onready var _face: Sprite2D = $Face
@onready var _lid: Polygon2D = $Lid
@onready var _lash: Line2D = $Lash
@onready var _tears: Tears = $Tears
@onready var _looks_at := look_at_point


func play(cue: Cue) -> void:
	match cue.name:
		&"score": _pain = maxf(_pain, minf(1, 0.35 + cue.strength / 1000))
		&"heart_hit", &"heart_torn":
			_pain = 1
			_tears.wounds += cue.strength
		&"cleared": _is_shut = true


func _process(delta: float) -> void:
	_time += delta
	_pain = maxf(0, _pain - delta * PAIN_LOSS)
	_looks_at = _looks_at.lerp(look_at_point, minf(1, delta * 14))
	_look()
	_move_lid(_opening(delta))


func _look() -> void:
	var way := _looks_at - (get_parent() as Node2D).transform * position
	var far := minf(1, way.length() / GAZE_REACH)
	var turn := Transform2D(way.angle(), Vector2.ZERO)
	var flat := Transform2D.IDENTITY.scaled(Vector2(1 - 0.16 * far, 1) * (1 - _pain * 0.25) * IRIS_SCALE)
	_iris.transform = turn * flat * turn.inverse()
	_iris.position = way.normalized() * far * GAZE


func _opening(delta: float) -> float:
	if _is_shut:
		return maxf(0, _open - delta * SHUTTING)
	var blink := fmod(_time, BLINK_EVERY) / BLINK_SECONDS
	return 1 - sin(blink * PI) if blink < 1 else 1 - _pain * 0.7


func _move_lid(open: float) -> void:
	if open == _open:
		return
	_open = open
	_face.texture = FACE_OPEN if open else FACE_SHUT
	_lid.visible = open > 0 and open < 1
	_lash.visible = _lid.visible
	var edge := _curve(lerpf(LID_SHUT, LID_OPEN, open))
	_lash.points = edge
	edge.reverse()
	_lid.polygon = _curve(LID_OPEN) + edge
	var to_picture := _face.transform.affine_inverse().translated(FACE_SHUT.get_size() / 2)
	_lid.uv = to_picture * _lid.polygon


static func _curve(bend: float) -> PackedVector2Array:
	var curve := PackedVector2Array()
	for i in LID_PIECES + 1:
		var way := i / float(LID_PIECES)
		curve.append(Vector2(lerpf(-HOLE, HOLE, way), 2 * way * (1 - way) * bend))
	return curve
