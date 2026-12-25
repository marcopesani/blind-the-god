class_name Gib
extends Sprite2D
## One piece of flesh that flies, bounces and comes to rest.

const SHEET := preload("res://game/art/gibs.webp")
const GRAVITY := 2900.0

var _speed := Vector2(randf_range(-490, 490), randf_range(-1050, -280))
var _spin := randf_range(-7, 7)
var _floor := Stage.STONE + randf_range(0, 12)


func _init(wide: float) -> void:
	texture = SHEET
	hframes = 3
	vframes = 3
	frame = randi() % 9
	rotation = randf() * TAU
	scale = Vector2.ONE * wide / 100.0
	_floor -= wide * 0.3


func _process(delta: float) -> void:
	_speed.y += GRAVITY * delta
	position += _speed * delta
	rotation += _spin * delta
	if position.x < 0 and _speed.x < 0 or position.x > Stage.WIDTH and _speed.x > 0:
		_speed.x *= -0.5
	if position.y < _floor or _speed.y < 0:
		return
	position.y = _floor
	_speed *= Vector2(0.55, -0.32)
	_spin *= 0.4
	if _speed.y > -105:
		set_process(false)
