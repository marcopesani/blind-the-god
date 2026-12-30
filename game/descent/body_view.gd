class_name BodyView
extends Node2D
## The long body of the descent, with the god at its top. It draws only the rows that can be seen, all from one
## picture, so it costs the same with ten rows or with hundreds. It shows its own copy of the [Body], because
## in the rules a throw is over long before the eyes have died here.

const SHEET := preload("res://game/art/body.webp")
const SHEET_COLUMNS := 8
const CELL := 160.0
## Places in the sheet. The whole eyes are first, in the order of [Magic], and then the scar and the heart like in [Body].
const IRIS := 8
const BALL := 14
const CAGED := 15
const LID := 16
const STITCHES := 17
const BED := 18
const DROP := 19

## Width of a whole cell of the sheet when an eye has its size on the stage.
const EYE_WIDTH := EyeView.RADIUS / 70 * CELL
const HEART_WIDTH := 146.0
const BED_WIDTH := 152.0
const GAZE := EyeView.RADIUS * 3.4
const SLIDE_SECONDS := 0.55
## Rows. A longer way would only cost time.
const LONGEST_SLIDE := 9.0
const BIRTH_SECONDS := 0.35

## What all eyes look at, in the units of the stage.
var focus: Vector2

var _body := Body.new()
## These shiver, because something is about to happen to them.
var _afraid: Dictionary[int, bool] = {}
## Seconds since these cells grew.
var _newborn: Dictionary[int, float] = {}
var _age := 0.0
var _whites: Array[Color] = []

@onready var _god: GodView = $God


func _ready() -> void:
	for hue in Magic.NAMES.size():
		_whites.append(Content.eye(hue).white)


func _process(delta: float) -> void:
	_age += delta
	_god.look_at_point = focus
	for cell: int in _newborn.keys():
		_newborn[cell] += delta
		if _newborn[cell] > BIRTH_SECONDS:
			_newborn.erase(cell)
	queue_redraw()


## Shows this body, and slides there from where the old one ended. [param grown] are cells that were empty until now.
func show_body(body: Body, grown: PackedInt32Array = []) -> void:
	var end := _body.lowest_row() + _body.drop
	var is_first := _body.count() == 0
	_body = body.copy()
	_newborn.clear()
	for cell in grown:
		_newborn[cell] = 0.0
	var depth := _body.drop * Board.ROW_HEIGHT * Stage.EYE
	position.y = depth
	if is_first or _body.count() == 0:
		return
	var way := clampf(end - _body.lowest_row() - _body.drop, -LONGEST_SLIDE, LONGEST_SLIDE) * Board.ROW_HEIGHT * Stage.EYE
	create_tween().tween_property(self, ^"position:y", depth, SLIDE_SECONDS).from(depth + way) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Where this cell is, in the units of the parent.
func place_of(cell: int) -> Vector2:
	return position + _spot(cell)


func places_of(cells: PackedInt32Array) -> PackedVector2Array:
	var places := PackedVector2Array()
	for cell in cells:
		places.append(place_of(cell))
	return places


func hue_of(cell: int) -> int:
	return _body.hue[cell]


func put(cell: int, hue: int) -> void:
	_body.put(cell, hue)
	_body.sewn[cell] = 0


## Takes these away.
func clear(cells: PackedInt32Array) -> void:
	_body.clear(cells)


func alive() -> PackedInt32Array:
	return PackedInt32Array(range(_body.hue.size()).filter(func(cell: int) -> bool: return not _body.is_empty(cell)))


func frighten(cells: PackedInt32Array) -> void:
	_afraid.clear()
	for cell in cells:
		_afraid[cell] = true


func _draw() -> void:
	var cells := _cells_in_sight()
	for cell in cells:
		_draw_piece(BED, _spot(cell), BED_WIDTH * _size_of(cell))
	for cell in cells:
		if _body.hue[cell] != Body.HEART:
			_draw_eye(cell)
	for cell in cells:
		if _body.hue[cell] == Body.HEART:
			_draw_heart(cell)


func _cells_in_sight() -> PackedInt32Array:
	var sight := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	var row_height := Board.ROW_HEIGHT * Stage.EYE
	var first := clampi(floori(sight.position.y / row_height) - 1, 0, _body.rows())
	var last := clampi(ceili(sight.end.y / row_height) + 1, first, _body.rows())
	var cells := PackedInt32Array()
	for cell in range(first * Body.COLS, last * Body.COLS):
		if _body.hue[cell] != Body.NONE:
			cells.append(cell)
	return cells


func _draw_eye(cell: int) -> void:
	var hue := _body.hue[cell]
	var at := _spot(cell)
	var width := EYE_WIDTH * _size_of(cell)
	if _afraid.has(cell):
		at += Vector2(sin(_age * 61 + cell), cos(_age * 53 + cell)) * 3
	if hue == Body.SCAR:
		_draw_piece(hue, at, width)
		return
	if _body.sewn[cell]:
		_draw_piece(STITCHES, at, width)
		return
	_draw_piece(BALL, at, width, _whites[hue])
	var way := (focus - position - at).limit_length(GAZE) / GAZE
	_draw_piece(IRIS + hue, at + way * EyeView.RADIUS * 0.25, width)
	_draw_piece(LID, at, width)


func _draw_heart(cell: int) -> void:
	var time := fmod(_age * (2.6 if _afraid.has(cell) else 1.25), 1)
	var beat := exp(-time * 9) + 0.6 * exp(-absf(time - 0.24) * 16)
	var at := _spot(cell)
	_draw_piece(CAGED if _body.sewn[cell] else Body.HEART, at, HEART_WIDTH * (1 + beat * 0.1))
	var pips := _body.life[cell] + _body.sewn[cell]      # one drop for every hit it can still take
	for i in pips:
		var pip := at + Vector2((i - (pips - 1) / 2.0) * EyeView.RADIUS * 0.5, EyeView.RADIUS * 1.02)
		_draw_piece(DROP, pip, 36, Color("#120405"))
		_draw_piece(DROP, pip, 25, Color("#ff3a28") if i < _body.life[cell] else Color("#b9b3a2"))


func _draw_piece(piece: int, at: Vector2, width: float, colour := Color.WHITE) -> void:
	@warning_ignore("integer_division")
	var corner := Vector2(piece % SHEET_COLUMNS, piece / SHEET_COLUMNS) * CELL
	draw_texture_rect_region(SHEET, Rect2(at - Vector2.ONE * width / 2, Vector2.ONE * width), Rect2(corner, Vector2.ONE * CELL), colour)


## Smaller than 1 while it grows.
func _size_of(cell: int) -> float:
	return ease(_newborn[cell] / BIRTH_SECONDS, 0.4) if _newborn.has(cell) else 1.0


static func _spot(cell: int) -> Vector2:
	return Vector2(Body.x_of(cell), Body.row_of(cell) * Board.ROW_HEIGHT + 0.5) * Stage.EYE
