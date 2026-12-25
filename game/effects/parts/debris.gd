class_name Debris
extends Node2D
## Throws pieces of flesh. They bounce on the altar and stay there until the night ends.

@export var where: Effect.Where
@export var pieces_min := 1
@export var pieces_max := 2
@export var size := 1.0


func play(_cue: Cue, effects: Effects) -> void:
	for i in randi_range(pieces_min, pieces_max):
		var gib := Gib.new(randf_range(30, 62) * size)
		gib.position = position
		effects.keep_on_altar(gib)
	queue_free()
