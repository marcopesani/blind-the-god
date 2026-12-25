class_name Audio
extends Node
## Plays the sound of each cue, game/audio/<cue>.tres, and the music of each mood, game/audio/moods/<mood>.tres.
## A cue without a file is silent. Music and sounds have a bus each, and the sounds echo in a stone hall.

const FOLDER := "res://game/audio/"
const VOICES := 24
const FADE_SECONDS := 2.2
const MOST_STEPS := 12.0

## Loaded at the start, so that the first use of a sound does not stop the game for a moment.
var _sounds: Dictionary[StringName, Sound] = {}
var _loops: Dictionary[AudioStream, AudioStreamPlayer] = {}
## When each cue may be heard again, in milliseconds.
var _rests: Dictionary[StringName, int] = {}
var _fade: Tween

@onready var _voices := _make_voices()


func _ready() -> void:
	for file in ResourceLoader.list_directory(FOLDER):
		if file.get_extension() == "tres":
			_sounds[file.get_basename()] = load(FOLDER + file)


func play(cue: Cue) -> void:
	var now := Time.get_ticks_msec()
	if now < _rests.get(cue.name, 0) or not _sounds.has(cue.name):
		return
	var sound := _sounds[cue.name]
	_rests[cue.name] = now + roundi(sound.rest * 1000)
	while sound:
		_start(sound, cue.strength)
		sound = sound.also


func set_mood(name: StringName) -> void:
	var mood: Mood = load(FOLDER + "moods/%s.tres" % name)
	for loop in mood.loops:
		if not _loops.has(loop):
			_loops[loop] = _make_loop(loop)
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	for loop in _loops:
		var player := _loops[loop]
		var volume: float = mood.loops.get(loop, 0.0)
		if volume:
			player.stream_paused = false
		_fade.tween_property(player, ^"volume_linear", volume, FADE_SECONDS)
		if not volume:
			_fade.tween_callback(player.set_stream_paused.bind(true)).set_delay(FADE_SECONDS)


func _start(sound: Sound, strength: float) -> void:
	if sound.delay:
		await get_tree().create_timer(sound.delay).timeout
	var pitch := sound.pitch + sound.pitch_per_strength * minf(strength, MOST_STEPS) + randf() * sound.pitch_chance
	_voices.play_stream(sound.files.pick_random(), 0, linear_to_db(sound.volume), pitch)


func _make_voices() -> AudioStreamPlaybackPolyphonic:
	var player := _make_player(AudioStreamPolyphonic.new(), &"Sound")
	player.stream.polyphony = VOICES
	player.play()
	return player.get_stream_playback()


func _make_loop(loop: AudioStream) -> AudioStreamPlayer:
	var player := _make_player(loop, &"Music")
	player.volume_linear = 0
	player.play()
	return player


func _make_player(stream: AudioStream, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	add_child(player)
	return player
