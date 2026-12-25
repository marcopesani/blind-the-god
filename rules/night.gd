class_name Night
extends RefCounted
## One night against the god: what is on the table, and everything the player can do.
## Aim with [method plan], throw with [method land]. Use cards with [method play], [method arm] and [method burn].

enum Outcome { NONE, CLEARED, TAKEN }

const CANDLES := 5
const BLOOD_START := 10
const BLOOD_MAX := 30
const HEART_BLOOD := 5
## Blood for a burned card.
const BURN_BLOOD := 3
## Flattest throw, in radians from either side.
const AIM_MARGIN := 0.17

## The fields that [method to_data] keeps, besides the board and the deck.
const SAVED: Array[StringName] = [&"score", &"candles", &"candles_full", &"blood", &"boons", &"barred",
		&"intent", &"loaded", &"next", &"outcome"]

var number: int
var score: int
var board: Board
var deck: Deck
## How many colours this night has.
var hues: int
var candles := CANDLES
var candles_full := CANDLES
var blood := BLOOD_START
## How many of each rite are at work.
var boons: Dictionary[StringName, int] = {}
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


## What a throw gave. [member turn] is null unless it woke the god.
class Landing:
	var gained := 0
	var turn: Turn = null


## [param chance] decides the order of the cards and all that the god does.
func _init(night: int, cards: Array[StringName], chance: Dice, start_score := 0) -> void:
	number = night
	score = start_score
	hues = Layout.hues_of(night)
	intent = God.moves_of(night)[0]
	_chance = chance
	var dice := Dice.new(night * 7028)
	board = Layout.build(night, dice)
	deck = Deck.new(cards, chance)
	_reload(dice)


## Goes on with a night from [method to_data]. A field that an older version did not save keeps its first value.
static func from_data(data: Dictionary, chance: Dice) -> Night:
	var night := Night.new(data.number, [], Dice.new(0))
	night._chance = chance
	night.board = Board.from_data(data.board)
	night.deck = Deck.from_data(data.deck, chance)
	for field in SAVED:
		night.set(field, data.get(field, night.get(field)))
	return night


## Everything but [member armed], which costs nothing until the throw.
func to_data() -> Dictionary:
	var data := { number = number, board = board.to_data(), deck = deck.to_data() }
	for field in SAVED:
		data[field] = get(field)
	return data


#region Throwing

## All that a throw at this angle would do, in radians. A quarter turn is straight up.
func plan(angle: float) -> Shot:
	var dir := Vector2(cos(angle), -sin(angle))
	return armed.plan(self, dir) if armed else match_eyes(fly(dir), [loaded])


## Plays out what was planned.
func land(shot: Shot) -> Landing:
	_change_board(shot)
	var landing := Landing.new()
	var burst := shot.matched.size() + (0 if shot.groups.is_empty() else 1)
	var falls := shot.fallen.size()
	landing.gained = burst * 10 + shot.struck.size() * 15 + 10 * falls * (falls + 1) + shot.slain.size() * 500
	if armed:
		_pay(armed)
	bleed(burst + falls * (2 + power_of(&"thirst")) + shot.slain.size() * HEART_BLOOD)
	if not shot.free:
		candles += shot.relit - 1

	if board.hearts().is_empty():
		outcome = Outcome.CLEARED
		landing.gained += board.eyes.size() * 20
	else:
		if candles <= 0:
			candles = candles_full
			deck.new_round()
			landing.turn = God.act(self, _chance)
		if board.is_past_wire():
			outcome = Outcome.TAKEN

	score += landing.gained
	if shot.cell != Board.NOWHERE:
		loaded = next
		next = Magic.NONE
	armed = null
	if not shot.free:
		deck.draw()
	_reload(_chance)
	return landing


func swap_eyes() -> void:
	var held := loaded
	loaded = next
	next = held


## The way of the eye in the claws, before it matches anything.
func fly(dir: Vector2) -> Shot:
	var flight := board.flight(dir)
	var shot := Shot.new()
	shot.points = flight.points
	shot.cell = flight.cell
	shot.hue = loaded
	return shot


## Bursts the groups that the thrown eye makes with these colours, and all that follows.
func match_eyes(shot: Shot, colours: Array[int]) -> Shot:
	for hue in colours:
		var cells := board.flood([shot.cell], func(eye: Eye) -> bool: return eye.is_open() and eye.hue == hue)
		if cells.size() > 2:
			shot.groups[hue] = cells
	return foresee(shot)


## Fills in all that follows from the groups of the shot and from the direct hits of an aimed card.
func foresee(shot: Shot, hits: Array[Eye] = []) -> Shot:
	for hue in shot.groups:
		for cell: Vector2i in shot.groups[hue].slice(1):
			shot.matched.append(board.eyes[cell])
	for eye in hits:
		_strike(shot, eye, armed.name)
	var opened: Dictionary[Eye, bool] = {}
	var turned: Dictionary[Eye, bool] = {}
	for hue in shot.groups:
		var cells: Array[Vector2i] = shot.groups[hue]
		var magic := Magic.of(hue)
		var by := Magic.NAMES[hue]
		var power := power_of(by)
		var beside := board.around(cells, 1)
		var reached: Dictionary[Eye, bool] = {}      # a group hits a heart once, however it reaches it
		for eye in magic.strikes(board, cells, power):
			reached[eye] = true
		for eye in beside:
			if eye.is_heart():
				reached[eye] = true
			elif eye.sewn:
				opened[eye] = true
		for eye in reached:
			_strike(shot, eye, by, 1 + power)
		for eye in magic.turns(board, cells, power):
			if not eye.is_heart():
				turned[eye] = true
		shot.relit += magic.relights(cells, power)
	shot.relit = mini(shot.relit, candles_full - candles + 1)

	for heart: Eye in shot.wounds.keys():
		if shot.wounds[heart] >= heart.life + int(heart.sewn):
			shot.slain.append(heart)
			shot.wounds.erase(heart)
	var left := Board.new()
	left.eyes = board.eyes.duplicate()
	left.remove(shot.matched)
	left.remove(shot.struck.keys())
	left.remove(shot.slain)
	shot.fallen = left.loose_eyes()
	left.remove(shot.fallen)
	var stays := func(eye: Eye) -> bool: return left.eyes.has(eye.cell)
	shot.opened.assign(opened.keys().filter(stays))
	shot.turned.assign(turned.keys().filter(stays))
	return shot


func _strike(shot: Shot, eye: Eye, by: StringName, force := 1) -> void:
	if eye.is_heart():
		shot.wounds[eye] = shot.wounds.get(eye, 0) + force
	elif eye not in shot.matched and not shot.struck.has(eye):
		shot.struck[eye] = by


func _change_board(shot: Shot) -> void:
	if shot.cell != Board.NOWHERE and shot.groups.is_empty():
		board.add(Eye.new(shot.cell, shot.hue))
	board.remove(shot.matched)
	board.remove(shot.struck.keys())
	board.remove(shot.slain)
	board.remove(shot.fallen)
	for heart in shot.wounds:
		heart.life -= shot.wounds[heart] - int(heart.sewn)      # the cage takes the first hit
		heart.sewn = false
	for eye in shot.opened:
		eye.sewn = false
	for eye in shot.turned:
		eye.hue = Magic.ROT
		eye.sewn = false


## The claws hold only colours that are open on the board, or any colour of the night if none is.
func _reload(dice: Dice) -> void:
	var seen: Dictionary[int, bool] = {}
	for eye in board.open_eyes():
		seen[eye.hue] = true
	var usable: Array = seen.keys() if seen else range(hues)
	if loaded not in usable:
		loaded = usable[dice.below(usable.size())]
	if next not in usable:
		next = usable[dice.below(usable.size())]

#endregion
#region Cards

func power_of(rite: StringName) -> int:
	return boons.get(rite, 0)


func price(card: Card) -> int:
	return maxi(0, card.cost - 2 * power_of(&"needle"))


func can_afford(card: Card) -> bool:
	return price(card) <= blood


## Uses a rite, or a spell that works at once.
func play(card: Card) -> void:
	assert(card.kind != Card.SHOT and can_afford(card))
	_pay(card)
	if card.kind == Card.RITE:
		boons[card.name] = power_of(card.name) + 1
		deck.draw()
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
