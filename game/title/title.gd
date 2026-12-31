class_name Title
extends Screen
## The first screen: one card for each way to play, and what is rarely needed around them.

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
@onready var _view: Control = $SafeArea/Column/View
@onready var _start_again: Button = $SafeArea/Column/StartAgain


func _ready() -> void:
	var climbs := progress.run.night > 1 or progress.night != null
	# Who burned to ashes stands before the first night again, but with stigmata.
	var descends := descent.number > 1 or descent.night != null or not descent.stigmata.is_empty()
	$SafeArea/Column/Begin.night = progress.run.night if climbs else 0
	$SafeArea/Column/Descend.night = descent.number if descends else 0
	_start_again.visible = climbs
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


## The picture covers the screen. It goes up until its eye is in the free place between the title and the cards,
## and the dark below it has the same colour as the empty screen.
func _place_eye() -> void:
	var picture := _background.texture.get_size()
	var cover := size / picture
	_background.size = picture * maxf(cover.x, cover.y)
	var free := _view.get_global_rect().get_center().y
	_background.position = Vector2((size.x - _background.size.x) / 2, minf(0, free - EYE.y * _background.size.y))


## Where the painted eye is on the screen.
func _eye_place() -> Vector2:
	return _background.position + EYE * _background.size


func _on_begin_pressed() -> void:
	finished.emit(null)


func _on_descend_pressed() -> void:
	finished.emit(DESCEND)


## The first tap only asks, because the cards are lost.
func _on_start_again_pressed() -> void:
	var question := "Lose night %s and all your cards? Tap again" % Content.roman(progress.run.night)
	if _start_again.text == question:
		finished.emit(START_AGAIN)
	_start_again.text = question


func _on_settings_pressed() -> void:
	settings_wanted.emit()
