class_name Falling
extends Node2D
## An eye that was cut loose. It frees itself on the altar.

signal landed(at: Vector2)

const GRAVITY := 3400.0

var _speed := Vector2(randf_range(-150, 150), randf_range(-350, -150))


func _process(delta: float) -> void:
	_speed.y += GRAVITY * delta
	position += _speed * delta
	rotation += _speed.x * delta / Stage.EYE
	if position.y > Stage.STONE - 30:
		landed.emit(position)
		queue_free()
