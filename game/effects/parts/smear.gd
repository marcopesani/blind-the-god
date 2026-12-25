class_name Smear
extends Node2D
## Blood that hits the glass of the screen and runs down.

@export var where: Effect.Where
@export var count := 1


func play(_cue: Cue, effects: Effects) -> void:
	for i in count:
		effects.smear()
	queue_free()
