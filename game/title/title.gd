class_name Title
extends Screen
## The first screen: begin, go on, or start again.

## The result when the player gives up the climb.
const START_AGAIN := &"start_again"

## Set before the screen opens.
var progress: Progress

@onready var _start_again: Button = $SafeArea/Buttons/StartAgain


func _ready() -> void:
	var has_begun := progress.run.night > 1 or progress.night != null
	if has_begun:
		$SafeArea/Buttons/Begin.text = "Continue night " + Content.roman(progress.run.night)
	_start_again.visible = has_begun
	mood_changed.emit(&"calm")


func _on_begin_pressed() -> void:
	finished.emit(null)


## The first tap only asks, because the cards are lost.
func _on_start_again_pressed() -> void:
	const QUESTION := "Lose all your cards? Tap again"
	if _start_again.text == QUESTION:
		finished.emit(START_AGAIN)
	_start_again.text = QUESTION


func _on_settings_pressed() -> void:
	settings_wanted.emit()
