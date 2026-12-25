class_name Deck
extends RefCounted
## The cards of one night: to draw, in the hand, and used.

const HAND := 3

var pile: Array[Card] = []
var hand: Array[Card] = []
## Used cards. They wait for the god to move.
var resting: Array[Card] = []

var _chance: Dice


func _init(names: Array[StringName], chance: Dice) -> void:
	_chance = chance
	for card_name in names:
		pile.append(Card.named(card_name))
	_chance.shuffle(pile)
	draw(HAND)


static func from_data(data: Dictionary, chance: Dice) -> Deck:
	var deck := Deck.new([], chance)
	deck.pile.assign(data.pile.map(Card.named))
	deck.hand.assign(data.hand.map(Card.named))
	deck.resting.assign(data.resting.map(Card.named))
	return deck


func to_data() -> Dictionary:
	var name_of := func(card: Card) -> StringName: return card.name
	return { pile = pile.map(name_of), hand = hand.map(name_of), resting = resting.map(name_of) }


## Takes cards while the hand has room and the pile has cards.
func draw(count := 1) -> void:
	for i in mini(count, mini(HAND - hand.size(), pile.size())):
		hand.append(pile.pop_back())


func use(card: Card) -> void:
	hand.erase(card)
	if card.comes_back():
		resting.append(card)


## The card is gone until the night ends.
func burn(card: Card) -> void:
	hand.erase(card)


func swap_hand() -> void:
	resting.append_array(hand)
	hand.clear()
	draw(HAND)


func new_round() -> void:
	pile.append_array(resting)
	resting.clear()
	_chance.shuffle(pile)
	draw(HAND)
