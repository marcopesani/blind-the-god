class_name Shake
extends Node2D
## Shakes the screen. 1 is the strongest.

@export var where: Effect.Where
@export_range(0, 1) var force := 0.5
## More force for the strength of the cue.
@export var force_per_strength := 0.0


func play(cue: Cue, effects: Effects) -> void:
	effects.shake(minf(1, force + force_per_strength * cue.strength))
	queue_free()
