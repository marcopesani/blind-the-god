class_name DescentNight
extends Vigil
## One night of the descent: a long [Body], and chains of magic. Aim with [method plan], throw with [method land].

const DECK: Array[StringName] = [&"nail", &"nail", &"mirror", &"swarm", &"vein", &"dark", &"door", &"vein"]
const LEAST_CANDLES := 3
const GROUP := 3
## Eyes that must die for the player to be in a rage.
const RAGE := 50.0
## Throws without a burst that count for the next chain, and after how many the eye is golden.
const MOST_CHARGE := 3
const GOLD := 2
## A golden eye is deep when this many rows hang lower.
const DEEP := 3
## The row where the lowest eyes are after each throw: for a night, and for a guardian.
const LINE := 7
const GUARDIAN_LINE := 8
## The claws hold colours from this many rows above the lowest one.
const ROWS_IN_SIGHT := 5
## A throw that kills this many closes the wound. Rows with this many eyes or fewer fall out then.
const WOUND := 12
const SPARSE := 4
const BLOOD_FOR_KILLS := 8
const CARD_DRAWS := Deck.HAND

## The fields that [method to_data] keeps, besides the chamber, the body and the deck.
const SAVED: Array[StringName] = [&"candles", &"candles_full", &"blood", &"barred", &"intent", &"loaded", &"next", &"outcome",
		&"links", &"charge", &"rage", &"is_rage_spent", &"last_falls", &"eaten", &"throws", &"size_at_start", &"hearts_at_start",
		&"biggest", &"longest"]

var chamber: Chamber
var body: Body
var marks: Marks
## How many times every chain can go on in this night, before what the marks add.
var links: int
## Throws without a burst since the last chain. Each makes the next chain longer.
var charge := 0
var rage := 0.0
## A rage comes only once before the god moves.
var is_rage_spent := false
## Eyes that fell with the last throw.
var last_falls := 0
## For the relic that feeds on eyes.
var eaten := 0
var throws := 0
var size_at_start: int
var hearts_at_start: int
## The most eyes that one throw killed, and the longest chain.
var biggest := 0
var longest := 0

var _is_peeking := false


## What a throw gave.
class Landing:
	## What the god did, or null if it did not move.
	var turn: DescentGod.Move = null
	## Magics that reached a new level.
	var grown: Dictionary[int, int] = {}
	## Rows fell out and the rest moved together, or null.
	var closing: Body.Closing = null


## [param chance] decides the order of the cards and all that the god does. With [param wounded], the body of
## a night that was lost is still there.
func _init(of_chamber: Chamber, of_marks: Marks, chain_links: int, chance: Dice, wounded: Body = null) -> void:
	chamber = of_chamber
	marks = of_marks
	links = chain_links
	number = chamber.number
	_chance = chance
	if marks.sum(Mark.Gift.DYE):
		chamber.dye = marks.strongest_magic()
	body = wounded if wounded else BodyLayout.build(chamber)
	body.drop = _resting_drop()
	size_at_start = body.count()
	hearts_at_start = body.hearts().size()
	candles_full = maxi(LEAST_CANDLES, CANDLES + marks.sum(Mark.Gift.CANDLES) - _candles_lost())
	candles = candles_full
	rage = RAGE if marks.sum(Mark.Gift.READY_RAGE) else 0.0
	deck = Deck.new(DECK, chance)
	intent = DescentGod.foretell(chamber.act, chance)
	_reload()


## Goes on with a night from [method to_data]. A field that an older version did not save keeps its first value.
static func from_data(data: Dictionary, of_marks: Marks, chance: Dice) -> DescentNight:
	var of_chamber := Chamber.of(data.number, data.door)
	of_chamber.heat = data.heat
	var night := DescentNight.new(of_chamber, of_marks, 0, Dice.new(0), Body.from_data(data.body))
	night._chance = chance
	night.body.drop = data.body.drop
	night.deck = Deck.from_data(data.deck, chance)
	for field in SAVED:
		night.set(field, data.get(field, night.get(field)))
	return night


## Everything but [member armed], which costs nothing until the throw.
func to_data() -> Dictionary:
	var data := { number = number, door = chamber.door, heat = chamber.heat, body = body.to_data(), deck = deck.to_data() }
	for field in SAVED:
		data[field] = get(field)
	return data


func discount() -> int:
	return marks.sum(Mark.Gift.DISCOUNT)


func is_raging() -> bool:
	return chamber.special == &"frenzy" or rage >= RAGE and not is_rage_spent


## The eye in the claws matches every colour, and one more eye is enough.
func is_golden() -> bool:
	return chamber.special == &"mirrors" or charge >= GOLD


func has_exploding_hearts() -> bool:
	return chamber.special == &"hearts" or marks.sum(Mark.Gift.EXPLODING_HEARTS) > 0


## An eye that can be in a group. Stitches keep it out, unless a relic cuts them.
func can_match(cell: int) -> bool:
	return body.is_eye(cell) and (not body.sewn[cell] or marks.sum(Mark.Gift.SCISSORS) > 0)


func relight(count: int) -> void:
	candles = mini(candles_full, candles + count)


#region Throwing

## All that a throw at this angle would do, in radians. A quarter turn is straight up.
func plan(angle: float) -> Cast:
	if armed:
		return armed.cast(self, angle)
	return _match(fly(angle))


## Only the first magic of [method plan]. A long chain takes too much time to work out for every move of a finger.
func peek(angle: float) -> Cast:
	_is_peeking = true
	var cast := plan(angle)
	_is_peeking = false
	return cast


## The second throw that a relic gives, as in a mirror. Null if there is none, or if it would not burst.
func plan_twin(first: Cast, angle: float) -> Cast:
	if outcome != Outcome.NONE or first.cell == Body.NOWHERE or not marks.sum(Mark.Gift.TWIN):
		return null
	var cast := fly(PI - angle)
	cast.hue = first.hue
	cast.is_free = true
	return null if _match(cast).is_stuck() else cast


func new_cast() -> Cast:
	var cast := Cast.new()
	cast.is_raging = is_raging()
	if _is_peeking:
		cast.most_links = 1
	return cast


## The way of the eye in the claws, before it matches anything.
func fly(angle: float) -> Cast:
	var flight := body.flight(angle)
	var cast := new_cast()
	cast.points = flight.points
	cast.cell = flight.cell
	cast.hue = loaded
	cast.is_deep = flight.cell != Body.NOWHERE and body.lowest_row() - Body.row_of(flight.cell) >= DEEP
	return cast


## Sets off the groups that the thrown eye makes with these colours. Without a group, the eye stays there.
func match_groups(cast: Cast, colours: Array) -> Cast:
	var bursts: Array[Cast.Burst] = []
	if cast.cell != Body.NOWHERE:
		for colour: int in colours:
			var cells := _group_of(cast.cell, colour)
			if cells.size() >= GROUP - int(is_golden() or marks.sum(Mark.Gift.PAIRS) > 0):
				var group := Cast.Burst.new(colour, cells)
				bursts.append(group)
				for mark in marks.owned():
					bursts.append_array(mark.more_bursts(group))
	if bursts:
		Chain.new(self, cast).burst(bursts)
	else:
		_stick(cast)
	return cast


## Plays out what was planned.
func land(cast: Cast) -> Landing:
	var landing := Landing.new()
	if armed:
		_pay(armed)
	if cast.cell != Body.NOWHERE and not cast.is_free:
		loaded = next
		next = Magic.NONE
	armed = null
	if cast.is_raging:
		rage = 0
		is_rage_spent = true
	body = cast.body
	throws += int(not cast.is_free)
	biggest = maxi(biggest, cast.total())
	longest = maxi(longest, cast.links())
	landing.grown = marks.learn(cast.lessons)
	_reward(cast)
	if not cast.is_free:
		candles = mini(candles_full, candles - 1 + cast.relit)
	deck.draw(CARD_DRAWS)
	for mark in marks.owned():
		mark.on_landed(self, cast)
	if body.hearts() and cast.total() >= WOUND:
		var hearts := body.hearts().size()
		landing.closing = body.close_wound(SPARSE)
		bleed((hearts - body.hearts().size()) * HEART_BLOOD)
	if body.hearts().is_empty():
		outcome = Outcome.CLEARED
		return landing
	body.drop = maxi(body.drop, _resting_drop())
	if candles <= 0:
		landing.turn = DescentGod.act(self, _chance)
		candles = candles_full
		is_rage_spent = false
		deck.new_round()
	if body.is_past_wire():
		outcome = Outcome.TAKEN
	_reload()
	return landing


## Blood, rage and a longer next chain.
func _reward(cast: Cast) -> void:
	bleed(mini(BLOOD_FOR_KILLS, cast.killed) + cast.fallen.size() * (1 + marks.sum(Mark.Gift.THIRST)) + cast.slain.size() * HEART_BLOOD)
	rage += cast.total() * (1 + 0.25 * marks.sum(Mark.Gift.RAGE))
	if cast.is_stuck():
		charge = mini(MOST_CHARGE + marks.sum(Mark.Gift.PATIENCE), charge + 1)
	elif not cast.is_free:
		charge = 0
	if not cast.is_free:
		last_falls = cast.fallen.size()


## The eye stays on the body. With a relic, the groups around it catch its colour.
func _stick(cast: Cast) -> void:
	cast.body = body.copy()
	if cast.cell == Body.NOWHERE:
		return
	cast.body.put(cast.cell, cast.hue)
	if not marks.sum(Mark.Gift.STAIN):
		return
	for beside in body.around(cast.cell):
		if body.is_eye(beside) and beside not in cast.stained:
			for cell in body.group(beside, body.hue[beside], true):
				cast.body.hue[cell] = cast.hue
				cast.body.sewn[cell] = 0
				cast.stained.append(cell)


func _group_of(cell: int, colour: int) -> PackedInt32Array:
	return body.group(cell, colour, marks.sum(Mark.Gift.SCISSORS) > 0)


func _match(cast: Cast) -> Cast:
	if is_golden():
		cast.hue = _best_colour(cast)
	return match_groups(cast, [cast.hue])


## The colour that makes the largest group there.
func _best_colour(cast: Cast) -> int:
	var best := cast.hue
	var most := 1
	if cast.cell != Body.NOWHERE:
		for hue in Magic.NAMES.size():
			var size := _group_of(cast.cell, hue).size()
			if size > most:
				most = size
				best = hue
	return best


func _candles_lost() -> int:
	return (mini(2, chamber.heat) if chamber.is_guardian else 0) + int(chamber.door == &"bone") + int(chamber.heat >= 4)


## How far down the body must be so that its lowest eyes are at the line. Fervour brings them closer to the wire.
func _resting_drop() -> int:
	var line := (GUARDIAN_LINE if chamber.is_guardian else LINE) + int(chamber.heat >= 2) + int(chamber.heat >= 10)
	return mini(9 if chamber.heat >= 10 else 8, line) - body.lowest_row()


## The claws hold only colours that are open near the wire, or any colour of the night if none is.
func _reload() -> void:
	var seen: Dictionary[int, bool] = {}
	for cell in range(maxi(0, body.lowest_row() - ROWS_IN_SIGHT) * Body.COLS, body.hue.size()):
		if body.is_eye(cell) and not body.sewn[cell]:
			seen[body.hue[cell]] = true
	var usable: Array = seen.keys() if seen else range(chamber.hues)
	if loaded not in usable:
		loaded = usable[_chance.below(usable.size())]
	if next not in usable:
		next = usable[_chance.below(usable.size())]

#endregion
