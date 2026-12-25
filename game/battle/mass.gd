class_name Mass
extends Node2D
## The god and the mass of eyes and hearts that hangs from it. It moves down when the god leans.

const LEAN_SECONDS := 0.35
## The middle of the god's own eye.
const GOD_EYE := Vector2(450, -169)

## What all eyes look at, in the units of the stage.
var focus: Vector2

var _views: Dictionary[Eye, EyeView] = {}

@onready var _god: GodView = $God
@onready var _flesh: Flesh = $Flesh
@onready var _eyes: Node2D = $Eyes


func _process(_delta: float) -> void:
	for view: EyeView in _views.values():
		view.look(focus - position)
	_god.look_at_point = focus


func hang(board: Board) -> void:
	position.y = _depth(board)
	for eye: Eye in board.eyes.values():
		add(eye)


## Where this eye hangs, on the stage, also when it is not there yet.
func place_of(eye: Eye) -> Vector2:
	return place_at(eye.cell)


func place_at(cell: Vector2i) -> Vector2:
	return position + _spot(cell)


func places_of(eyes: Array) -> PackedVector2Array:
	return PackedVector2Array(eyes.map(place_of))


func has_view(eye: Eye) -> bool:
	return _views.has(eye)


func add(eye: Eye) -> EyeView:
	var view := EyeView.new()
	view.eye = eye
	view.position = _spot(eye.cell)
	_views[eye] = view
	_eyes.add_child(view)
	if not eye.is_heart():      # hearts lie on top
		_eyes.move_child(view, 0)
	_grow_flesh()
	return view


func grow(eye: Eye) -> void:
	var view := add(eye)
	view.scale = Vector2.ZERO
	view.create_tween().tween_property(view, ^"scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Shows what changed on this eye: its colour, stitches or life.
func refresh(eye: Eye) -> void:
	if _views.has(eye):
		_views[eye].refresh()


## Eyes in this list shiver.
func frighten(eyes: Array) -> void:
	for eye: Eye in _views:
		_views[eye].is_afraid = eye in eyes


func view_of(eye: Eye) -> EyeView:
	return _views[eye]


## Takes the eye out of the mass. The caller owns the view from here on.
func release(eye: Eye) -> EyeView:
	var view := _views[eye]
	_views.erase(eye)
	_grow_flesh()
	return view


func lean(board: Board) -> void:
	create_tween().tween_property(self, ^"position:y", _depth(board), LEAN_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## The eyes around a hit give way for a moment.
func push(from: Vector2) -> void:
	for view: EyeView in _views.values():
		var way := view.position + position - from
		var far := way.length() / Stage.EYE
		if far > 0.1 and far < 2.4:
			view.nudge(way.normalized() * 13 * (1 - far / 2.4))


func _depth(board: Board) -> float:
	return board.drop * Board.ROW_HEIGHT * Stage.EYE


func _spot(cell: Vector2i) -> Vector2:
	return Stage.at(Vector2(cell.x + 0.5 + cell.y % 2 / 2.0, cell.y * Board.ROW_HEIGHT + 0.5))


func _grow_flesh() -> void:
	_flesh.spots = PackedVector2Array(_views.keys().map(func(eye: Eye) -> Vector2: return _spot(eye.cell)))
