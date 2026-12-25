class_name Blot
extends Sprite2D
## A splash of blood that stays on the wall until the night ends.

@export var where: Effect.Where
@export var width_min := 140.0
@export var width_max := 310.0


func play(_cue: Cue, effects: Effects) -> void:
	frame = randi() % (hframes * vframes)
	rotation = randf() * TAU
	scale = Vector2.ONE * randf_range(width_min, width_max) / (texture.get_width() / float(hframes))
	effects.keep_on_wall(self)
