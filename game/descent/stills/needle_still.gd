extends Node2D
## Three cards of the hand, whose prices go down by one. Then there is enough blood for the first.

const CARD := preload("res://game/card/card_view.tscn")
const CARDS: Array[StringName] = [&"nail", &"swarm", &"mirror"]
const BLOOD := 7
const SCALE := 0.86
const TOP := 530.0
const OLD_SECONDS := 1.2

var _views: Array[CardView] = []


func _ready() -> void:
	for card in CARDS:
		var view: CardView = CARD.instantiate()
		view.card = Card.named(card)
		view.scale = Vector2.ONE * SCALE
		view.position = Vector2(Stage.WIDTH * (_views.size() + 0.5) / CARDS.size() - CardView.SIZE.x / 2, TOP)
		add_child(view)
		view.show_state(view.card.cost, BLOOD, false)
		_views.append(view)
	if not Effects.calm:
		await create_tween().tween_interval(OLD_SECONDS).finished
	for view in _views:
		view.show_state(view.card.cost - 1, BLOOD, false)
