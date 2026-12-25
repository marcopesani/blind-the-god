class_name DeckScreen
extends Screen
## Before each night: what to know about it, and the deck, made again from all the owned cards.
## Its result is the chosen cards.

const TILE := preload("res://game/deck/card_tile.tscn")

## Set before the screen opens.
var run: Run


func _ready() -> void:
	%Night.text = "Night " + Content.roman(run.night)
	var news := Content.news(run.night)
	%News.text = "\n".join(news.lines)
	for icon in news.icons:
		var picture := TextureRect.new()
		picture.texture = icon
		%Icons.add_child(picture)
	_lay_out_cards()
	_count()
	mood_changed.emit(&"calm")
	cued.emit(Cue.new(&"toll"))


func _lay_out_cards() -> void:
	var cards := run.cards.map(Card.named)
	cards.sort_custom(_comes_first)
	var chosen := run.deck.duplicate()
	var fresh := run.fresh
	for card: Card in cards:
		var tile: CardTile = TILE.instantiate()
		tile.card = card
		tile.button_pressed = card.name in chosen
		chosen.erase(card.name)
		tile.is_fresh = card.name == fresh
		if tile.is_fresh:
			fresh = &""
			_tell(card)
		tile.pressed.connect(_on_tile_pressed.bind(card))
		%Tiles.add_child(tile)


## Rites come first, and the same cards stand together.
static func _comes_first(a: Card, b: Card) -> bool:
	if (a.kind == Card.RITE) != (b.kind == Card.RITE):
		return a.kind == Card.RITE
	return String(a.name) < String(b.name)


func _on_tile_pressed(card: Card) -> void:
	cued.emit(Cue.new(&"pick"))
	_tell(card)
	_count()


func _tell(card: Card) -> void:
	var face := Content.card(card.name)
	%About.text = "%s: %s" % [face.title, face.details]


func _count() -> void:
	var too_many := _chosen().size() - Run.DECK
	var cards := "1 card" if absi(too_many) == 1 else "%d cards" % absi(too_many)
	if too_many > 0:
		%Count.text = "Tap %s to leave out" % cards
	elif too_many < 0:
		%Count.text = "Tap %s to put in" % cards
	else:
		%Count.text = "Your deck: %d cards" % Run.DECK
	%Count.modulate = Color("#ff7a5c") if too_many else Color.WHITE
	%Start.disabled = too_many != 0


func _chosen() -> Array[StringName]:
	var chosen: Array[StringName] = []
	for tile: CardTile in %Tiles.get_children():
		if tile.button_pressed:
			chosen.append(tile.card.name)
	return chosen


func _on_start_pressed() -> void:
	finished.emit(_chosen())
