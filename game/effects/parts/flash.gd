class_name Flash
extends Node2D
## Lights up the whole screen for a moment.

@export var where: Effect.Where
@export var colour := Color.WHITE
@export var seconds := 0.3


func play(_cue: Cue, effects: Effects) -> void:
	effects.flash(colour, seconds)
	queue_free()
