class_name Vigil
extends RefCounted
## What every night has, whatever hangs from the roof: candles, blood, cards, and two eyes in the claws.
## Use cards with [method play], [method arm] and [method burn].

enum Outcome { NONE, CLEARED, TAKEN }

const CANDLES := 5
const BLOOD_START := 10
const BLOOD_MAX := 30
const HEART_BLOOD := 5
## Blood for a burned card.
const BURN_BLOOD := 3
## Flattest throw, in radians from either side.
const AIM_MARGIN := 0.17

var number: int
var deck: Deck
var candles := CANDLES
var candles_full := CANDLES
var blood := BLOOD_START
## Turns that the god will miss.
var barred := 0
## What the god will do when the candles are out.
var intent: StringName
## The colour in the claws, and the one after it.
var loaded := Magic.NONE
var next := Magic.NONE
## The aimed card that the next throw uses, or null.
var armed: Card = null
var outcome := Outcome.NONE

var _chance: Dice


## What the god will do when the candles are out: its intent, or "barred" when it misses the turn.
func next_move() -> StringName:
	return &"barred" if barred else intent


func swap_eyes() -> void:
	var held := loaded
	loaded = next
	next = held


#region Cards

## How much less every card costs.
func discount() -> int:
	return 0


func price(card: Card) -> int:
	return maxi(0, card.cost - discount())


func can_afford(card: Card) -> bool:
	return price(card) <= blood


## Uses a rite, or a spell that works at once.
func play(card: Card) -> void:
	assert(card.kind != Card.SHOT and can_afford(card))
	_pay(card)
	card.play(self)


## Puts an aimed card in the claws, for the next throw. Set [member armed] to null to take it back.
func arm(card: Card) -> void:
	assert(card.kind == Card.SHOT and can_afford(card))
	armed = card


## Gives up a card for blood.
func burn(card: Card) -> void:
	deck.burn(card)
	bleed(BURN_BLOOD)


func _pay(card: Card) -> void:
	blood -= price(card)
	deck.use(card)


## Gives blood to the player.
func bleed(amount: int) -> void:
	blood = mini(BLOOD_MAX, blood + amount)

#endregion
