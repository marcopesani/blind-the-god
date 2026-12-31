class_name Claws
extends Node2D
## What the player throws next: the claws with the eye or the aimed card, and the small eye that waits in the dish.

const CLAW := preload("res://game/art/claw.webp")
const DISH := preload("res://game/art/dish.webp")
const GLOW := preload("res://game/battle/glow.tres")
const HOME := Board.CANNON * Stage.EYE
## A tap here changes the two eyes.
const SWAP_AREA := Rect2(240, Stage.WIRE, 300, 400)
const CLAW_SCALE := 146.0 / 317.0
## Height in the picture where the hand ends and the arm starts, and where it holds the eye.
const NECK := 420 * 0.74
const PALM := 420 * 0.345
const MISSILE_LENGTH := 190.0
## Around an eye that matches every colour.
const RING := EyeView.RADIUS + 12
const RING_WIDTH := 11.0

## The eye matches every colour: a ring of all of them turns around it.
var is_golden := false

var _loaded := EyeView.new()
var _next := EyeView.new()
var _missile := Sprite2D.new()
var _is_empty := false
var _angle := PI / 2
var _age := 0.0

@onready var _sigil: Sprite2D = $Sigil


func _ready() -> void:
	for part: Node2D in [_next, _loaded, _missile]:
		add_child(part)
	_next.position = Stage.NEXT
	_next.scale = Vector2.ONE * 0.7
	_sigil.position = HOME


func _process(delta: float) -> void:
	_age += delta
	_sigil.rotation = _age * 0.5
	queue_redraw()


func hold(night: Vigil, held: EyeFace) -> void:
	var card := Content.card(night.armed.name) if night.armed else null
	if _is_empty or held != _loaded.face:
		_arrive()
	_is_empty = false
	_sigil.visible = card != null
	_loaded.face = held
	_next.face = Content.eye(night.next)
	_missile.texture = card.missile if card else null
	if _missile.texture:
		_missile.scale = Vector2.ONE * MISSILE_LENGTH / _missile.texture.get_height()
	_loaded.visible = _missile.texture == null


## The held eye takes this look where it is.
func wear(face: EyeFace) -> void:
	if face != _loaded.face:
		_loaded.face = face


## The sigil burns while a card that works at once is held over the board.
func call_magic(is_calling: bool) -> void:
	_sigil.visible = is_calling


## The claws are empty until they [method hold] again.
func release() -> void:
	_is_empty = true
	_sigil.hide()
	_loaded.hide()
	_missile.texture = null


func point(angle: float, focus: Vector2) -> void:
	_angle = angle
	_missile.position = HOME - Vector2(0, 10)
	_missile.rotation = PI / 2 - angle
	_loaded.look(focus if focus != HOME else HOME + Vector2(cos(angle), -sin(angle)) * 100)
	_next.look(focus)


func _arrive() -> void:
	var tween := _loaded.create_tween().set_parallel()
	tween.tween_property(_loaded, ^"position", HOME, 0.16).from(Stage.NEXT)
	tween.tween_property(_loaded, ^"scale", Vector2.ONE, 0.16).from(Vector2.ONE * 0.7)


func _draw() -> void:
	var arm := 420 - NECK
	draw_set_transform(Vector2(HOME.x, Stage.STONE - arm * CLAW_SCALE), 0, Vector2.ONE * CLAW_SCALE)
	draw_texture_rect_region(CLAW, Rect2(-317 / 2.0, 0, 317, arm), Rect2(0, NECK, 317, arm))
	draw_set_transform(HOME, (PI / 2 - _angle) * 0.14, Vector2.ONE * CLAW_SCALE)
	draw_texture_rect_region(CLAW, Rect2(-317 / 2.0, -PALM, 317, NECK), Rect2(0, 0, 317, NECK))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(DISH, Rect2(Stage.NEXT.x - 49, Stage.STONE - 58.6, 98, 58.6), false)
	if _loaded.visible:
		draw_texture_rect(GLOW, Rect2(HOME - Vector2(110, 110), Vector2(220, 220)), false, Color(_loaded.face.glow, 0.55 + sin(_age * 3) * 0.08))
		if is_golden:
			_draw_colours()
	_draw_swap()


func _draw_colours() -> void:
	var step := TAU / Magic.NAMES.size()
	draw_circle(HOME, RING, Color(0, 0, 0, 0.6), false, RING_WIDTH + 6, true)
	for hue in Magic.NAMES.size():
		draw_arc(HOME, RING, _age + hue * step, _age + (hue + 0.86) * step, 12, Content.eye(hue).glow, RING_WIDTH, true)


## Two arrows over the small eye: it can change places with the other one.
func _draw_swap() -> void:
	var colour := Color("#e6dcc3")
	for turn: float in [0.0, PI]:
		draw_set_transform(Stage.NEXT - Vector2(0, 66), turn)
		draw_arc(Vector2.ZERO, 19, PI * 1.08, PI * 1.85, 12, colour, 4.6, true)
		draw_colored_polygon([Vector2(27, -8.5), Vector2(10, -8.5), Vector2(19, 7)], colour)
