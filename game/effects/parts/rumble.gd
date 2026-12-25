class_name Rumble
extends Node2D
## Makes the phone vibrate.

static var is_on := true

@export var where: Effect.Where
@export var milliseconds := 20


func play(_cue: Cue, _effects: Effects) -> void:
	if is_on:
		Input.vibrate_handheld(milliseconds)
	queue_free()
