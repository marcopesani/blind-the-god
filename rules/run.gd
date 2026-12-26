class_name Run
extends RefCounted
## A climb through the nights: how far, the score, and the cards. A lost night is played again.

## Cards in the deck of one night.
const DECK := 8
## Most cards of one kind that a player is offered.
const COPIES := 3
const FIRST_CARDS: Array[StringName] = [&"nail", &"nail", &"mirror", &"swarm", &"vein", &"fire", &"acid", &"frost"]

## The fields that [method to_data] keeps.
const SAVED: Array[StringName] = [&"night", &"score", &"cards", &"deck", &"fresh"]

var night := 1
var score := 0
## Every card that the player owns.
var cards: Array[StringName] = FIRST_CARDS.duplicate()
## The cards put in for the next night. After a reward it holds one too many.
var deck: Array[StringName] = FIRST_CARDS.duplicate()
## The card taken after the last night, or empty.
var fresh := &""


## A field that an older version did not save keeps its first value, and cards that no longer exist are left out.
static func from_data(data: Dictionary) -> Run:
	var run := Run.new()
	for field in SAVED:
		run.set(field, data.get(field, run.get(field)))
	var known := Card.all()
	var exists := func(card: StringName) -> bool: return card in known
	run.cards = run.cards.filter(exists)
	run.deck = run.deck.filter(exists)
	return run


func to_data() -> Dictionary:
	var data := {}
	for field in SAVED:
		data[field] = get(field)
	return data


## Starts the night with a deck chosen from [member cards].
func start_night(chosen: Array[StringName], chance: Dice) -> Night:
	assert(can_use(chosen))
	deck = chosen.duplicate()
	fresh = &""
	return Night.new(night, chosen, chance, score)


## A deck has exactly [constant DECK] cards, all owned.
func can_use(chosen: Array[StringName]) -> bool:
	return chosen.size() == DECK \
			and chosen.all(func(card: StringName) -> bool: return chosen.count(card) <= cards.count(card))


## Three different cards to choose from after a night, only for colours of the next one. Fewer, or none,
## when the player has nearly all of them.
## One is new to the player, if there is any.
func offer(chance: Dice) -> Array[StringName]:
	var pool := Card.all().filter(func(card: StringName) -> bool:
		return Magic.NAMES.find(card) < Layout.hues_of(night + 1) and cards.count(card) < COPIES)
	chance.shuffle(pool)
	var fresh := pool.find_custom(func(card: StringName) -> bool: return card not in cards)
	if fresh > 0:
		pool.push_front(pool.pop_at(fresh))
	var offered: Array[StringName] = []
	offered.assign(pool.slice(0, 3))
	chance.shuffle(offered)
	return offered


## The night is won: keep its score, take one card, if there is any, and go up.
func climb(won: Night, card: StringName) -> void:
	assert(won.outcome == Night.Outcome.CLEARED)
	score = won.score
	if card:
		cards.append(card)
		deck.append(card)
	fresh = card
	night += 1
