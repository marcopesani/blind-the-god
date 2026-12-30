class_name Omen
extends Node2D
## What a long chain wakes up behind the body: the room goes dark, a sigil turns, and the eye of the god opens wide.

const IRIS := preload("res://game/art/godiris.webp")
const DARK := Color("#080305")
const WAKE := 1.5
const SLEEP := 2.5
const SIGIL_ALPHA := 0.8

## From 0 to 1, how dark it should be.
var dark := 0.0
var has_sigil := false
var has_eye := false

var _dark := 0.0
var _sigil := 0.0
var _eye := 0.0
var _age := 0.0

@onready var _picture: Sprite2D = $Sigil


## Everything goes back to sleep.
func rest() -> void:
	dark = 0
	has_sigil = false
	has_eye = false


func _process(delta: float) -> void:
	_age += delta
	_dark = lerpf(_dark, dark, 1 - exp(-delta * 6))
	_sigil = _next(_sigil, has_sigil, delta)
	_eye = _next(_eye, has_eye, delta)
	visible = _dark > 0.01 or _sigil > 0 or _eye > 0
	_picture.position = _middle()
	_picture.rotation = _age * 0.7
	_picture.scale = Vector2.ONE * (1.05 + 0.1 * sin(_age * 3.3)) * Stage.WIDTH / _picture.texture.get_width()
	_picture.modulate.a = _sigil * SIGIL_ALPHA
	queue_redraw()


func _draw() -> void:
	draw_rect(_sight().grow(Stage.EYE), Color(DARK, _dark))
	if _eye:
		var wide := Stage.WIDTH * (1 + 0.15 * _eye)
		draw_texture_rect(IRIS, Rect2(_middle() - Vector2(wide, wide * _eye) / 2, Vector2(wide, wide * _eye)), false, Color(1, 1, 1, _eye * 0.8))


func _middle() -> Vector2:
	return Vector2(Stage.WIDTH / 2, _sight().position.y + _sight().size.y * ChainShow.EYE_LEVEL)


## What the screen shows, in the units of the stage.
func _sight() -> Rect2:
	return get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()


static func _next(value: float, is_awake: bool, delta: float) -> float:
	return minf(1, value + delta * WAKE) if is_awake else maxf(0, value - delta * SLEEP)
