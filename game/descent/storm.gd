class_name Storm
extends Node2D
## All that flies around while a chain burns: sparks, mist, blood, flesh, rings, lightning and falling eyes.
## Each kind is one [Cloud] among the children. [code]tier[/code] says how wild the chain is, from 0 to 4.

const BLOOD := Color("#b0141a")
const DUST: Array[int] = [5, 7, 9, 12, 15]
## With fewer flashes and shakes also comes less dust.
const CALM_DUST := 0.3
## The rings start this many times smaller. Same as the growth of their cloud.
const RING_GROWTH := 10.0

var _sight := Rect2()

@onready var _arcs: Arcs = $Arcs
@onready var _sparks: Cloud = $Sparks
@onready var _mist: Cloud = $Mist
@onready var _drops: Cloud = $Drops
@onready var _shards: Cloud = $Shards
@onready var _rings: Cloud = $Rings
@onready var _gibs: Cloud = $Gibs
@onready var _rain: Cloud = $Rain
@onready var _blood: Cloud = $Blood
@onready var _lights: Array[Color] = _make_lights()


## Lets time pass.
func move(delta: float) -> void:
	_sight = (get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()).grow(Stage.EYE)
	_arcs.move(delta)
	for part in get_children():
		if part is Cloud:
			part.move(delta)


func can_see(at: Vector2) -> bool:
	return at.y > _sight.position.y and at.y < _sight.end.y


## A magic goes off here.
func burst(at: Vector2, hue: int, tier: int) -> void:
	if not can_see(at):
		return
	var film: Cloud = get_node(NodePath(Magic.NAMES[hue].capitalize()))
	film.emit(at, Vector2.ZERO, 0.5, 260 + tier * 55, Color.WHITE * (1 - tier * 0.12))
	ring(at, hue, 160 + tier * 50, 0.38 + tier * 0.04)
	for i in ceili(DUST[tier] * (CALM_DUST if Effects.calm else 1.0)):
		_throw_dust(at, hue, randf_range(300, 900 + tier * 200), i)


func ring(at: Vector2, hue: int, radius: float, seconds: float) -> void:
	_rings.emit(at, Vector2.ZERO, seconds, radius * 2 / RING_GROWTH, _lights[hue])


## An eye dies here.
func gore(at: Vector2, hue: int, tier: int) -> void:
	if not can_see(at):
		return
	for i in 2 + int(tier > 1):
		_drops.emit(at, _any_way(500) + Vector2(0, -250), randf_range(0.5, 0.9), randf_range(14, 34), BLOOD)
	if randf() < 0.55:
		_gibs.emit_frame(randi() % 9, at, Vector2(randf_range(-500, 500), randf_range(-900, -100)), randf_range(0.8, 1.3), randf_range(45, 95))
	if hue < _lights.size():
		_sparks.emit(at, _any_way(700), randf_range(0.25, 0.5), randf_range(16, 30), _lights[hue])
	_blood.emit(at, Vector2.ZERO, 0.32, 170)


func wound(at: Vector2, is_deadly: bool) -> void:
	if not can_see(at):
		return
	_blood.emit(at, Vector2.ZERO, 0.7 if is_deadly else 0.4, 600 if is_deadly else 300)
	for i in 34 if is_deadly else 10:
		var speed := _any_way(1500 if is_deadly else 800) + Vector2(0, -300)
		if i % 5:
			_drops.emit(at, speed, randf_range(0.6, 1.3), randf_range(20, 60), BLOOD)
		else:
			_gibs.emit_frame(randi() % 9, at, speed, randf_range(0.6, 1.3), randf_range(60, 120))
	if is_deadly:
		ring(at, Magic.FIRE, 700, 0.7)


## An eye becomes rot, or a thrown eye stays.
func breathe(at: Vector2, hue: int) -> void:
	if can_see(at):
		for i in 4:
			_mist.emit(at, _any_way(150), 0.7, 62, _lights[hue])


func link(from: Vector2, to: Vector2, hue: int, tier: int) -> void:
	if can_see(to):
		_arcs.strike(from, to, _lights[hue], 9 + tier * 4, 0.3)


func bolt(from: Vector2, to: Vector2) -> void:
	if can_see(to):
		_arcs.strike(from, to, _lights[Magic.BOLT], 7)


func rift(height: float) -> void:
	if can_see(Vector2(0, height)):
		_arcs.open_rift(height)


## This one falls down past the altar. [param look] is an eye, a scar or a heart from [Body].
func fall(at: Vector2, look: int) -> void:
	_rain.emit_frame(look, at, Vector2(randf_range(-150, 150), randf_range(-300, 100)), 1.6, BodyView.EYE_WIDTH)


func _throw_dust(at: Vector2, hue: int, speed: float, i: int) -> void:
	var way := Vector2.from_angle(randf() * TAU) * speed
	match hue:
		Magic.FIRE: _sparks.emit(at, way + Vector2(0, -400), randf_range(0.5, 1.1), randf_range(26, 50), _lights[hue])
		Magic.ACID: _drops.emit(at + Vector2(randf_range(-60, 60), 0), Vector2(randf_range(-150, 150), randf_range(100, 600)),
				randf_range(0.5, 1), randf_range(26, 48), _lights[hue])
		Magic.FROST: _shards.emit(at, Vector2.from_angle((i % 6) * TAU / 6 + randf_range(-0.06, 0.06)) * speed * 1.7,
				randf_range(0.3, 0.6), randf_range(40, 90), _lights[hue])
		Magic.BOLT: _sparks.emit(at, way * 2, randf_range(0.12, 0.35), randf_range(20, 38), _lights[hue])
		Magic.ROT: _mist.emit(at, way * 0.5, randf_range(0.7, 1.4), randf_range(45, 95), _lights[hue])
		_:      # the void pulls it in
			var seconds := randf_range(0.35, 0.6)
			var from := way.normalized() * Vector2(260, 140)
			_mist.emit(at + from, -from / seconds, seconds, randf_range(30, 55), _lights[hue])


static func _any_way(speed: float) -> Vector2:
	return Vector2(randf_range(-speed, speed), randf_range(-speed, speed))


static func _make_lights() -> Array[Color]:
	var lights: Array[Color] = []
	for hue in Magic.NAMES.size():
		lights.append(Content.eye(hue).light)
	return lights
