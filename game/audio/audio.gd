class_name Audio
extends Node
## Plays the sound with the name of each cue, and the music of each mood.


func play(cue: Cue) -> void:
	var path := "res://game/audio/%s.ogg" % cue.name
	if not ResourceLoader.exists(path):
		return
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func set_mood(_mood: StringName) -> void:
	pass
