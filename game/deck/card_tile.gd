class_name CardTile
extends Button
## One owned card. It is pressed when it is in the deck.

const LEFT_OUT := Color(1, 1, 1, 0.4)

## Set before it enters the tree.
var card: Card
## Taken after the last night.
var is_fresh := false


func _ready() -> void:
	$Picture.card = card
	$Picture.is_glowing = is_fresh
	$Name.text = Content.card(card.name).title
	$Price.text = str(card.cost)
	_show_state(button_pressed)


func _show_state(is_in: bool) -> void:
	modulate = Color.WHITE if is_in else LEFT_OUT
	$Picture.border = Color("#c9ab6c") if is_in else Color("#3a2c22")
