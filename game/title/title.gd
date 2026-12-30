class_name Title
extends Screen
## The first screen: climb or descend, or start the climb again.

## The result when the player gives up the climb.
const START_AGAIN := &"start_again"
## The result when the player goes down instead.
const DESCEND := &"descend"

## The middle of the eye, in parts of the picture.
const EYE := Vector2(0.5055, 0.5515)
## How far the eye turns, in parts of the picture, and how far away a thing must be for that, in canvas units.
const GAZE := Vector2(0.022, 0.004)
const GAZE_REACH := 500.0

## Set before the screen opens.
var progress: Progress
var descent: Descent

var _gaze := Vector2.ZERO
var _finger := Vector2.INF

@onready var _background: TextureRect = $Background
@onready var _living: ShaderMaterial = _background.material
@onready var _start_again: Button = $SafeArea/Buttons/StartAgain


func _ready() -> void:
	var has_begun := progress.run.night > 1 or progress.night != null
	if has_begun:
		$SafeArea/Buttons/Begin.text = "Climb on, night " + Content.roman(progress.run.night)
	if descent.number > 1 or descent.night:
		$SafeArea/Buttons/Descend.text = "Descend, night " + Content.roman(descent.number)
	_start_again.visible = has_begun
	_living.set_shader_parameter(&"eye", EYE)
	mood_changed.emit(&"calm")


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_finger = event.position


## The eye follows the finger. Before the first touch it looks at the player.
func _process(delta: float) -> void:
	var way := (_finger - _eye_place()).limit_length(GAZE_REACH) / GAZE_REACH if _finger.is_finite() else Vector2.ZERO
	_gaze = _gaze.lerp(way * GAZE, minf(1, delta * 8))
	_living.set_shader_parameter(&"gaze", _gaze)


## Where the painted eye is on the screen. The picture covers the screen and keeps its middle there.
func _eye_place() -> Vector2:
	var picture := _background.texture.get_size()
	var cover := size / picture
	return size / 2 + (EYE - Vector2.ONE / 2) * picture * maxf(cover.x, cover.y)


func _on_begin_pressed() -> void:
	finished.emit(null)


func _on_descend_pressed() -> void:
	finished.emit(DESCEND)


## The first tap only asks, because the cards are lost.
func _on_start_again_pressed() -> void:
	const QUESTION := "Lose all your cards? Tap again"
	if _start_again.text == QUESTION:
		finished.emit(START_AGAIN)
	_start_again.text = QUESTION


func _on_settings_pressed() -> void:
	settings_wanted.emit()
