class_name Effects
extends Node2D
## Shows the effect with the name of each cue: the scene game/effects/<name>.tscn, with an [Effect] at its root.


func play(cue: Cue) -> void:
	var path := "res://game/effects/%s.tscn" % cue.name
	if not ResourceLoader.exists(path):
		return
	var effect: Effect = load(path).instantiate()
	effect.cue = cue
	add_child(effect)
