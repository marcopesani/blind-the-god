class_name Hand
extends Control
## The cards that the player can use. They rest half hidden at the bottom edge, and follow the finger.

signal picked(card: Card)
signal dragged(card: Card, at: Vector2)
signal dropped(card: Card, at: Vector2)
signal tapped(card: Card)
signal cancelled

## Height of a resting card on the screen, as a part of its width.
const VISIBLE_PART := 0.64
const TILT := deg_to_rad(3)
const SECONDS := 0.2
const BIGGEST_CARD := 300.0
const LESSON_EVERY := 2.0

## The player aims, so the cards make room.
var is_quiet := false
## The night is over.
var is_away := false
## The finger has carried the held card out of the hand, so the card itself goes back and hides nothing.
var is_card_out := false:
	set(value):
		if value != is_card_out:
			is_card_out = value
			_arrange()
## A new player should learn to play a card: the first one that is ready leaps now and then.
var is_teaching := false

var _views: Dictionary[Card, CardView] = {}
var _held: CardView
var _pressed_at: Vector2
var _has_moved := false
var _shift := 0.0
var _lesson := 0.0

@onready var _pile: Control = $Pile
@onready var _count: Label = $Pile/Count


func _process(delta: float) -> void:
	var goal := size.y if is_away else CardView.SIZE.x * _card_scale() * 0.24 if is_quiet else 0.0
	_shift = lerpf(_shift, goal, minf(1, delta * 12))
	position.y = _shift
	modulate.a = 1 - 0.3 * minf(1, _shift / 60)
	_lesson = _lesson + delta if is_teaching and not _held else 0.0
	if _lesson > LESSON_EVERY:
		_lesson = 0
		var pupil := get_views().find_custom(func(view: CardView) -> bool: return view.is_ready)
		if pupil >= 0:
			get_views()[pupil].leap()


## Sizes the cards for this much room.
func fit(room: Vector2) -> void:
	size = room
	_arrange()


func get_resting_height() -> float:
	return CardView.SIZE.x * _card_scale() * VISIBLE_PART


## Makes the cards on the screen equal to the hand: new ones slide in, used ones leave.
func show_cards(night: Night) -> void:
	for card: Card in _views.keys():
		if card not in night.deck.hand:
			_views[card].leave()
			_views.erase(card)
	for card in night.deck.hand:
		if not _views.has(card):
			_views[card] = _add(card)
		_views[card].show_state(night.price(card), night.blood, night.armed == card)
	_count.text = str(night.deck.pile.size())
	_arrange()


func _add(card: Card) -> CardView:
	var view: CardView = preload("res://game/card/card_view.tscn").instantiate()
	view.card = card
	add_child(view)
	view.position = Vector2(size.x, size.y)
	view.rotation = 0.4
	view.gui_input.connect(_on_card_input.bind(view))
	return view


func _card_scale() -> float:
	return minf(minf((size.x - 100) / 3.9, size.y * 0.14), BIGGEST_CARD) / CardView.SIZE.x


## Places are for the top left corner of a card. The cards turn around their middle.
func _arrange() -> void:
	var card_scale := _card_scale()
	var width := CardView.SIZE.x * card_scale
	var order := get_views()
	for i in order.size():
		var view := order[i]
		var from_middle := i - (order.size() - 1) / 2.0
		var sink := -40.0 if view.is_chosen else 0.0 if view.is_ready else 25.0
		view.scale = Vector2.ONE * card_scale
		var place := Vector2(size.x / 2 + from_middle * width * 1.045 - width / 2, size.y - get_resting_height() + sink)
		var tilt := 0.0 if view.is_chosen else from_middle * TILT
		if view == _held and not is_card_out:
			place.y -= width * 1.2
			tilt = 0.0
			view.scale *= 1.13
			place.x -= width * 0.065
		view.go_to(place, tilt, SECONDS)
	_pile.scale = Vector2.ONE * card_scale
	_pile.position = Vector2(minf(size.x - 120 * card_scale, size.x / 2 + width * 1.72), size.y - get_resting_height() + width * 0.12)


## The cards on the screen, from left to right.
func get_views() -> Array[CardView]:
	var order: Array[CardView] = []
	order.assign(_views.values())
	return order


func _on_card_input(event: InputEvent, view: CardView) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not _held:
			_hold(view)
			_pressed_at = event.global_position
			_has_moved = false
			picked.emit(view.card)
		elif _held == view and not event.pressed:
			_hold(null)
			if event.canceled:
				cancelled.emit()
			elif _has_moved:
				dropped.emit(view.card, event.global_position)
			else:
				tapped.emit(view.card)
	elif event is InputEventMouseMotion and _held == view:
		_has_moved = _has_moved or event.global_position.distance_to(_pressed_at) > Battle.TAP
		if _has_moved:
			dragged.emit(view.card, event.global_position)


func _hold(view: CardView) -> void:
	_held = view
	is_card_out = false
	if view:
		view.move_to_front()
	_arrange()
