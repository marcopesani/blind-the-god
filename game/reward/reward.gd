class_name Reward
extends Screen
## After a won night: one new card out of three. Its result is the name of the card.

const CARD := preload("res://game/card/card_view.tscn")
const DEAL_SECONDS := 0.45
const TAKE_SECONDS := 0.6
const REST := Color(1, 1, 1, 0.62)

## Set before the screen opens.
var offer: Array[StringName]
## The cards that the player has already.
var owned: Array[StringName]

var _chosen: CardView


func _ready() -> void:
	for card_name in offer:
		_deal(card_name)
	_choose(%Choices.get_child(offer.size() / 2).get_child(0))
	mood_changed.emit(&"calm")


## The place of the card is a button that stays still, and the card moves on it.
func _deal(card_name: StringName) -> void:
	var view: CardView = CARD.instantiate()
	view.card = Card.named(card_name)
	view.pivot_offset = view.size / 2
	view.mouse_filter = MOUSE_FILTER_IGNORE
	var place := Button.new()
	place.theme_type_variation = &"PlainButton"
	place.custom_minimum_size = view.size
	place.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	place.add_child(view)
	place.pressed.connect(_on_card_pressed.bind(view))
	%Choices.add_child(place)
	view.position.y = 1600
	view.rotation = 0.25
	var fly := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	fly.tween_property(view, ^"position:y", 0.0, DEAL_SECONDS).set_delay(place.get_index() * 0.12)
	fly.tween_property(view, ^"rotation", 0.0, DEAL_SECONDS).set_delay(place.get_index() * 0.12)


func _on_card_pressed(view: CardView) -> void:
	cued.emit(Cue.new(&"pick"))
	_choose(view)


func _choose(view: CardView) -> void:
	_chosen = view
	for place in %Choices.get_children():
		var other: CardView = place.get_child(0)
		var is_chosen := other == view
		place.z_index = int(is_chosen)
		var move := create_tween().set_parallel()
		move.tween_property(other, ^"scale", Vector2.ONE * (1.05 if is_chosen else 0.94), 0.2)
		move.tween_property(other, ^"modulate", Color.WHITE if is_chosen else REST, 0.2)
		other.show_state(other.card.cost, other.card.cost, is_chosen)
	%About.text = Content.card(view.card.name).details
	%Figure.card = view.card
	var count := owned.count(view.card.name)
	if count:
		%About.text += " You have %d already." % count


func _on_take_pressed() -> void:
	%Take.disabled = true
	for place: Button in %Choices.get_children():
		place.disabled = true
	cued.emit(Cue.new(&"take"))
	var leave := create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	for place in %Choices.get_children():
		var is_taken := place.get_child(0) == _chosen
		leave.tween_property(place.get_child(0), ^"position:y", 700.0 if is_taken else 110.0, TAKE_SECONDS)
		leave.tween_property(place.get_child(0), ^"modulate:a", 0.0, TAKE_SECONDS)
		if is_taken:
			leave.tween_property(_chosen, ^"scale", Vector2.ONE * 0.35, TAKE_SECONDS)
	await leave.finished
	finished.emit(_chosen.card.name)
