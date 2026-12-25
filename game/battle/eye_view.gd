class_name EyeView
extends Node2D
## One eye or heart. It shows its [Eye] as it was at the last [method refresh].

const RADIUS := 47.0
const BALL := preload("res://game/art/ball.webp")
const HEARTS := preload("res://game/art/hearts.webp")
const GLOW := preload("res://game/battle/glow.tres")
## Seconds between two moments when an idle eye may look away.
const GLANCE := 1.7

var eye: Eye:
	set(value):
		eye = value
		_face = null if eye.is_heart() else Content.eye(eye.hue)
## Set instead of [member eye] for an eye that is not on the board.
var face: EyeFace:
	get: return _face
	set(value):
		_face = value
		if is_node_ready():
			refresh()
## It shivers because something is about to happen to it.
var is_afraid := false

var _face: EyeFace
var _is_sewn := false
var _life := 0
var _age := randf() * 9
var _glance := Vector2.ZERO
var _next_glance := randf() * GLANCE
var _nudge := Vector2.ZERO
var _struck := 0.0
var _iris := Sprite2D.new()
var _lid := Eyelid.new()


func _ready() -> void:
	_iris.show_behind_parent = false
	add_child(_iris)
	add_child(_lid)
	refresh()


func refresh() -> void:
	if eye:
		_face = null if eye.is_heart() else Content.eye(eye.hue)
		_is_sewn = eye.sewn
		if eye.life < _life:
			_struck = 1
		_life = eye.life
	_iris.visible = _face != null and not _is_sewn
	_lid.is_sewn = _is_sewn and _face != null
	_lid.visible = _face != null
	if _face:
		_iris.texture = _face.iris
		_lid.tears = _face.colour
	queue_redraw()


## Turns the iris to this point, in the units of the parent.
func look(at: Vector2) -> void:
	if not _iris.visible:
		return
	if is_afraid:
		_glance = Vector2.ZERO
	var way := _glance if _glance else (at - position).limit_length(RADIUS * 3.4) / (RADIUS * 3.4)
	var shrink := RADIUS * 1.44 / _iris.texture.get_width() * (0.86 if is_afraid else 1.0)
	var turn := way.angle()
	_iris.transform = Transform2D(turn, Vector2(shrink * (1 - 0.16 * way.length()), shrink), 0, way * RADIUS * 0.25) * Transform2D(-turn, Vector2.ZERO)


## Moves away for a moment and comes back.
func nudge(way: Vector2) -> void:
	var tween := create_tween()
	tween.tween_property(self, ^"_nudge", way, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, ^"_nudge", Vector2.ZERO, 0.23).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_age += delta
	var shake := Vector2(sin(_age * 61), cos(_age * 53)) * 3 if is_afraid else Vector2.ZERO
	var offset := _nudge + shake
	_draw_at(offset)
	if not _face:
		_struck = maxf(0, _struck - delta * 2.5)
		queue_redraw()
	elif _age > _next_glance:
		_next_glance = _age + GLANCE
		_glance = Vector2.from_angle(randf() * TAU) * 0.8 if randf() < 0.2 else Vector2.ZERO
		if randf() < 0.25:
			_lid.blink()


## Moves the drawing without moving the node, so that [member position] stays the true place.
func _draw_at(offset: Vector2) -> void:
	RenderingServer.canvas_item_set_transform(get_canvas_item(), Transform2D(rotation, scale, 0, position + offset))


func _draw() -> void:
	if _face:
		draw_texture_rect(BALL, Rect2(-RADIUS, -RADIUS, RADIUS * 2, RADIUS * 2), false, _face.white)
	else:
		_draw_heart()


func _draw_heart() -> void:
	var time := fmod(_age * (2.6 if is_afraid else 1.25), 1)
	var beat := exp(-time * 9) + 0.6 * exp(-absf(time - 0.24) * 16)
	var half := RADIUS * (1.46 + beat * 0.15 + _struck * 0.3)
	draw_circle(Vector2.ZERO, RADIUS * 1.3, Color("#0c0203b8"), true, -1, true)
	draw_texture_rect(GLOW, Rect2(-half * 1.5, -half * 1.5, half * 3, half * 3), false, Color(1, 0.16, 0.1, 0.5 + beat * 0.3))
	draw_texture_rect_region(HEARTS, Rect2(-half, -half, half * 2, half * 2), Rect2(200 if _is_sewn else 0, 0, 200, 200), Color(1.25, 1.1, 1.08))
	var pips := _life + int(_is_sewn)      # one drop for every hit it can still take
	for i in pips:
		var at := Vector2((i - (pips - 1) / 2.0) * RADIUS * 0.5, RADIUS * 1.02)
		draw_circle(at, RADIUS * 0.27, Color("#120405"), true, -1, true)
		draw_circle(at, RADIUS * 0.18, Color("#ff3a28") if i < _life else Color("#b9b3a2"), true, -1, true)
