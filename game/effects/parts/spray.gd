class_name Spray
extends CPUParticles2D
## Drops or sparks that fly out once.

@export var where: Effect.Where
## Takes the colour of the cue in place of its own.
@export var cue_colour := false


func play(cue: Cue, _effects: Effects) -> void:
	if cue_colour:
		color = cue.colour
	finished.connect(queue_free)
	emitting = true
