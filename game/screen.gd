class_name Screen
extends Control
## One full screen of the game. [Main] shows one at a time. A screen gets all it needs before it
## enters the tree, knows no other screen, and says that it is over with [signal finished].

## [param result] is what the player chose, if there is a choice.
signal finished(result: Variant)
@warning_ignore("unused_signal")
signal cued(cue: Cue)
## The music should change: calm, battle or danger.
@warning_ignore("unused_signal")
signal mood_changed(mood: StringName)
## The player wants to change the settings. The screen stays as it is underneath.
@warning_ignore("unused_signal")
signal settings_wanted

## The eye stays shut, and this screen is shown on its lids.
@export var is_on_lids := false
