class_name Run
extends RefCounted
## A climb through the nights: how far, the score, and the cards. A lost night is played again.

## Cards in the deck of one night.
const DECK := 8
## Most cards of one kind that a player is offered.
const COPIES := 3
const FIRST_CARDS: Array[StringName] = [&"nail", &"nail", &"mirror", &"swarm", &"vein", &"fire", &"acid", &"frost"]

var night := 1
var score := 0
## Every card that the player owns.
var cards: Array[StringName] = FIRST_CARDS.duplicate()


## Starts the night with a deck chosen from [member cards].
func start_night(deck: Array[StringName], chance: Dice) -> Night:
	assert(can_use(deck))
	return Night.new(night, deck, chance, score)


## A deck has exactly [constant DECK] cards, all owned.
func can_use(deck: Array[StringName]) -> bool:
	return deck.size() == DECK and deck.all(func(card: StringName) -> bool: return deck.count(card) <= cards.count(card))


## Three different cards to choose from after a night, only for colours of the next one.
## One is new to the player, if there is any.
func offer(chance: Dice) -> Array[StringName]:
	var pool := Card.COSTS.keys().filter(func(card: StringName) -> bool:
		return Magic.NAMES.find(card) < Layout.hues_of(night + 1) and cards.count(card) < COPIES)
	chance.shuffle(pool)
	var fresh := pool.find_custom(func(card: StringName) -> bool: return card not in cards)
	if fresh > 0:
		pool.push_front(pool.pop_at(fresh))
	var offered: Array[StringName] = []
	offered.assign(pool.slice(0, 3))
	chance.shuffle(offered)
	return offered


## The night is won: keep its score, take one card and go up.
func climb(won: Night, card: StringName) -> void:
	assert(won.outcome == Night.Outcome.CLEARED)
	score = won.score
	cards.append(card)
	night += 1
