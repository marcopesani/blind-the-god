class_name SettingsPanel
extends Control
## The settings, over any screen. A change works at once. Goes on while the game is paused.

signal closed
## A sound to hear how loud it is.
signal cued(cue: Cue)

const PRIVACY := "https://github.com/marcopesani/blind-the-god/blob/main/PRIVACY.md"
const LICENSES := preload("res://game/settings/licenses.tscn")

## Set before the panel opens.
var settings: Settings


func _ready() -> void:
	%Music.set_value_no_signal(settings.music)
	%Sound.set_value_no_signal(settings.sound)
	%Vibration.button_pressed = settings.vibration
	%Shakes.button_pressed = not settings.calm


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_done_pressed()


func _on_music_changed(value: float) -> void:
	settings.music = value


func _on_sound_changed(value: float) -> void:
	settings.sound = value


func _on_sound_drag_ended(_has_changed: bool) -> void:
	cued.emit(Cue.new(&"pick"))


func _on_vibration_toggled(is_on: bool) -> void:
	settings.vibration = is_on


func _on_shakes_toggled(is_on: bool) -> void:
	settings.calm = not is_on


func _on_done_pressed() -> void:
	settings.save()
	closed.emit()


func _on_privacy_pressed() -> void:
	OS.shell_open(PRIVACY)


func _on_licenses_pressed() -> void:
	var licenses: Licenses = LICENSES.instantiate()
	add_child(licenses)
	await licenses.closed
	licenses.queue_free()
