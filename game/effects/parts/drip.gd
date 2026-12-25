class_name Drip
extends Line2D
## Streaks that run down the wall and stay there until the night ends.

@export var where: Effect.Where
## Chance of a streak, so that not every wound drips.
@export_range(0, 1) var chance := 1.0
@export var spread := 0.0
@export var length_min := 80.0
@export var length_max := 320.0
@export var width_min := 3.0
@export var width_max := 9.0

var _left := 0.0
var _speed := 0.0


func play(_cue: Cue, effects: Effects) -> void:
	if randf() > chance:
		set_process(false)
		queue_free()
		return
	position.x += randf_range(-spread, spread)
	width = randf_range(width_min, width_max)
	_left = randf_range(length_min, length_max)
	_speed = randf_range(115, 320)
	points = [Vector2.ZERO, Vector2.ZERO]
	effects.keep_on_wall(self)


func _process(delta: float) -> void:
	var move := minf(_left, _speed * delta)
	_left -= move
	_speed *= 1 - delta * 0.5
	set_point_position(1, get_point_position(1) + Vector2(0, move))
	if _left <= 0:
		set_process(false)
