class_name SlowMotion
extends Node2D
## Slows the whole game down for a moment.

@export var where: Effect.Where
@export var seconds := 0.75
@export_range(0.05, 1) var speed := 0.22


func play(_cue: Cue, _effects: Effects) -> void:
	if Effects.calm:
		queue_free()
		return
	Engine.time_scale = speed
	get_tree().create_timer(seconds, true, false, true).timeout.connect(queue_free)


func _exit_tree() -> void:
	Engine.time_scale = 1
