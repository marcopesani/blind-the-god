class_name BodyView
extends Node2D
## The long body of the descent, with the god at its top. It draws only the rows that can be seen, all from one
## picture, so it costs the same with ten rows or with hundreds. It shows its own copy of the [Body], because
## in the rules a throw is over long before the eyes have died here.

const SHEET := preload("res://game/art/body.webp")
const NAIL := preload("res://game/art/nail_hot.webp")
const NAIL_SIZE := Vector2(26, 98)
const IRON := Color(0.5, 0.62, 0.95)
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
const SLIDE_SECONDS := 0.4
## Seconds until the rows are so close to their places that the player can aim well. Longer when the wound closes,
## because rows move different ways then.
const SETTLE_SECONDS := 0.2
const CLOSE_SECONDS := 0.35
## Rows. A longer way would only cost time.
const LONGEST_SLIDE := 9.0
const BIRTH_SECONDS := 0.35

## What all eyes look at, in the units of the stage.
var focus: Vector2

## Seconds that the last [method show_body] needs until the player can aim well. Zero when no row moved.
var settle_seconds := 0.0

var _body := Body.new()
## These shiver, because something is about to happen to them.
var _afraid: Dictionary[int, bool] = {}
## For each row, how far below its place it starts to slide, and how much of that way is left, from 1 to 0.
var _ways := PackedFloat32Array()
var _slide := 0.0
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


## Shows this body, and every row slides there from where it was. [param grown] are cells that were empty until now.
## When the wound has closed, [param rows] holds the old number of each row.
func show_body(body: Body, grown: PackedInt32Array = [], rows: PackedInt32Array = []) -> void:
	var down := _body.drop - body.drop
	var is_first := _body.count() == 0
	_body = body.copy()
	_newborn.clear()
	for cell in grown:
		_newborn[cell] = 0.0
	position.y = _body.drop * Board.ROW_HEIGHT * Stage.EYE
	_ways.resize(_body.rows())
	var closed := 0
	for row in _ways.size():
		if row < rows.size():
			closed = rows[row] - row
		_ways[row] = clampf(down + closed, -LONGEST_SLIDE, LONGEST_SLIDE) * Board.ROW_HEIGHT * Stage.EYE
	settle_seconds = 0
	if is_first or _body.count() == 0 or not Array(_ways).any(func(way: float) -> bool: return way != 0):
		return
	settle_seconds = CLOSE_SECONDS if closed else SETTLE_SECONDS
	_slide = 1
	create_tween().tween_property(self, ^"_slide", 0.0, SLIDE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Where this cell is, in the units of the parent.
func place_of(cell: int) -> Vector2:
	return position + _spot(cell)


func places_of(cells: PackedInt32Array) -> PackedVector2Array:
	var places := PackedVector2Array()
	for cell in cells:
		places.append(place_of(cell))
	return places


## Where these cells are when the rows have stopped.
func goals_of(cells: PackedInt32Array) -> PackedVector2Array:
	var goals := PackedVector2Array()
	for cell in cells:
		goals.append(position + _home(cell))
	return goals


func hearts() -> int:
	return _body.hearts().size()


## A heart takes some hits, and its cage the first of them.
func hit(heart: int, hits: int) -> void:
	_body.life[heart] -= hits - _body.sewn[heart]
	_body.sewn[heart] = 0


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
	for cell in cells:
		if _body.hook[cell]:
			_draw_nail(cell)


func _cells_in_sight() -> PackedInt32Array:
	var sight := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	var row_height := Board.ROW_HEIGHT * Stage.EYE
	sight = sight.grow(LONGEST_SLIDE * row_height * _slide)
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


## It goes through the outer edge of the eye into the wall.
func _draw_nail(cell: int) -> void:
	var side := -1 if Body.column_of(cell) == 0 else 1
	draw_set_transform(_spot(cell) + Vector2(side * EyeView.RADIUS * 0.45, 0), side * PI / 2)
	draw_texture_rect(NAIL, Rect2(-NAIL_SIZE.x / 2, -NAIL_SIZE.y, NAIL_SIZE.x, NAIL_SIZE.y), false, IRON)
	draw_set_transform(Vector2.ZERO)


func _draw_piece(piece: int, at: Vector2, width: float, colour := Color.WHITE) -> void:
	@warning_ignore("integer_division")
	var corner := Vector2(piece % SHEET_COLUMNS, piece / SHEET_COLUMNS) * CELL
	draw_texture_rect_region(SHEET, Rect2(at - Vector2.ONE * width / 2, Vector2.ONE * width), Rect2(corner, Vector2.ONE * CELL), colour)


## Smaller than 1 while it grows.
func _size_of(cell: int) -> float:
	return ease(_newborn[cell] / BIRTH_SECONDS, 0.4) if _newborn.has(cell) else 1.0


func _spot(cell: int) -> Vector2:
	return _home(cell) + Vector2(0, _ways[Body.row_of(cell)] * _slide)


func _home(cell: int) -> Vector2:
	return Vector2(Body.x_of(cell), Body.row_of(cell) * Board.ROW_HEIGHT + 0.5) * Stage.EYE
