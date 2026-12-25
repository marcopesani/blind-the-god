extends GutTest


# Given all sound files,
# when a cue asks for them,
# then each one is a sound with something to play.
func test_every_cue_has_something_to_play() -> void:
	for file in ResourceLoader.list_directory("res://game/audio/"):
		if file.get_extension() != "tres":
			continue
		var sound: Sound = load("res://game/audio/" + file)
		while sound:
			assert_gt(sound.files.size(), 0, file)
			assert_does_not_have(sound.files, null, file)
			sound = sound.also


# Given the music of the battle,
# when the mood becomes calm,
# then the calm music fades in and the battle music stops.
func test_mood_changes_the_music() -> void:
	var audio: Audio = add_child_autofree(Audio.new())
	audio.set_mood(&"battle")
	await wait_seconds(0.1)
	var battle := audio.find_children("", "AudioStreamPlayer", true, false).filter(_is_music)
	audio.set_mood(&"calm")
	await wait_seconds(Audio.FADE_SECONDS + 0.2)
	var calm := audio.find_children("", "AudioStreamPlayer", true, false).filter(_is_music).filter(
			func(player: AudioStreamPlayer) -> bool: return player not in battle)
	assert_eq(calm.map(func(player: AudioStreamPlayer) -> bool: return player.stream_paused), [false])
	assert_gt(calm[0].volume_linear, 0.5)
	for player: AudioStreamPlayer in battle:
		assert_true(player.stream_paused, player.stream.resource_path)


# Given a mood that changes and changes back before the fade ends,
# when the first fade would have ended,
# then the music still plays.
func test_quick_change_of_mood_does_not_stop_the_music() -> void:
	var audio: Audio = add_child_autofree(Audio.new())
	audio.set_mood(&"calm")
	await wait_seconds(0.3)
	var calm: AudioStreamPlayer = audio.find_children("", "AudioStreamPlayer", true, false).filter(_is_music)[0]
	audio.set_mood(&"battle")
	await wait_seconds(0.3)
	audio.set_mood(&"calm")
	await wait_seconds(Audio.FADE_SECONDS + 0.2)
	assert_false(calm.stream_paused)
	assert_gt(calm.volume_linear, 0.5)


static func _is_music(player: AudioStreamPlayer) -> bool:
	return player.bus == &"Music"
