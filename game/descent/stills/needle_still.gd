extends Still
## A card of the hand and its price, which goes down by one. Then there is enough blood for it.

const CARD := &"nail"
const BLOOD := 7
## The middle of the price on a card, and the ring around it.
const PRICE := Vector2(28, 38)
const RING := 58.0

var _has_mark := false

@onready var _card: CardView = $Card


func _enter_tree() -> void:
	$Card.card = Card.named(CARD)


func frame() -> Rect2:
	return Rect2(Vector2.ZERO, CardView.SIZE).grow(45)


func show_with(has_mark: bool) -> void:
	_has_mark = has_mark
	_card.show_state(_card.card.cost - int(has_mark), BLOOD, false)
	queue_redraw()


func _draw() -> void:
	if _has_mark:
		draw_arc(PRICE, RING, 0, TAU, 48, TrialGuide.GOLD, 6, true)
