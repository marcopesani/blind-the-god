class_name Descent
extends RefCounted
## The way down through the nights. Nothing that the player gained is ever lost. A lost night starts again with
## the wounds that the god has, and only fervour, the danger and speed of the descent, goes down.
## Only who burns to ashes, or loses under a pact, starts again from the first night, with their stigmata.

## What the player chooses between two nights, in this order. A step without options is left out.
const REWARD := &"reward"
const SECOND_REWARD := &"second_reward"
const ALTAR := &"altar"
const PLUNGE := &"plunge"
## After a guardian: go on, burn to ashes, or make a pact.
const FATE := &"fate"
## What to keep for ever before burning.
const STIGMA := &"stigma"
## What the pact gives.
const BARGAIN := &"bargain"
const DOORS := &"doors"
## The two sides of the altar.
const GIVE_FERVOR := &"give"
const TAKE_FERVOR := &"take"
const STAY := &"stay"
const ASHES := &"ashes"
const PACT := &"pact"

const OPTIONS := 3
## Marks to choose from when the night was won at the first try.
const MORE_OPTIONS := 4
const MOST_FERVOR := 40
const ALTAR_FERVOR := 3
## Fervour from which a guardian leaves two rewards.
const HOT := 5
## A night won with this many throws opens the floor, and the next night is skipped.
const PLUNGE_THROWS := 2
const FIRST_DOORS := 3
## The first act whose guardian opens the way to [constant FATE].
const ACT_OF_FATE := 2
const RELIC_CHANCE := 0.35
const NIGHTS_FOR_LINK := 5
## Rows that stay after the first defeat, and how many fewer after each one more.
const ROWS_LEFT := 11
const ROWS_LOST := 3
## From this many defeats, every heart is open and one hit from death.
const LAST_DEFEAT := 4

## The fields that [method to_data] keeps, besides the marks and the night.
const SAVED: Array[StringName] = [&"number", &"links", &"fervor", &"defeats", &"door", &"reward", &"seen", &"steps",
		&"options", &"door_rewards", &"biggest", &"longest", &"stigmata", &"is_bound"]

## The night that comes, or that is being played.
var number := 1
var marks := Marks.new()
## Links of a chain from the guardians that died.
var links := 1
## Grows with every night that is won at the first try, and halves with a defeat.
var fervor := 0
## How often this night was lost.
var defeats := 0
var door := &""
## The kind of the next reward, one of [constant Offers.KINDS].
var reward := &"magic"
## Every offer until now, so that the next ones are different.
var seen: Array = []
## What the player still has to choose. The first one is open, with [member options].
var steps: Array[StringName] = []
var options: Array[StringName] = []
## Marks that a new beginning cannot take, with their levels.
var stigmata: Dictionary[StringName, int] = {}
## The next defeat ends this descent.
var is_bound := false
## The kind of reward behind each door.
var door_rewards: Dictionary[StringName, StringName] = {}
## Records: the most eyes that one throw killed, and the longest chain.
var biggest := 0
var longest := 0
## The night that is being played, or null between two nights.
var night: DescentNight = null
var chance := Dice.new(randi())


## An empty dictionary gives a new descent. A field that an older version did not save keeps its first value.
static func from_data(data: Dictionary) -> Descent:
	var descent := Descent.new()
	if data.is_empty():
		return descent
	descent.chance = Dice.new(data.chance)
	descent.marks = Marks.from_data(data.marks)
	for field in SAVED:
		descent.set(field, data.get(field, descent.get(field)))
	if data.night:
		descent.night = DescentNight.from_data(data.night, descent.marks, descent.chance)
	return descent


func to_data() -> Dictionary:
	var data := { chance = chance.state, marks = marks.to_data(), night = night.to_data() if night else {} }
	for field in SAVED:
		data[field] = get(field)
	return data


## Opens the night, or the same one again with [param wounded], the body that is left from a defeat.
func start_night(wounded: Body = null) -> void:
	var chamber := Chamber.of(number, door)
	if not chamber.is_revenge:
		chamber.heat = fervor >> defeats
	@warning_ignore("integer_division")
	var more_links := (number - 1) / NIGHTS_FOR_LINK + defeats * (defeats + 1) / 2
	night = DescentNight.new(chamber, marks, links + more_links, chance, wounded)


## The night has an outcome. After a defeat it starts again at once, and after a victory there is something to choose.
func end_night() -> void:
	biggest = maxi(biggest, night.biggest)
	longest = maxi(longest, night.longest)
	if night.outcome == Vigil.Outcome.CLEARED:
		_win()
	elif is_bound:
		_begin_again()
	else:
		defeats += 1
		start_night(_wounded())


## Takes one of [member options] and goes on to the next step.
func choose(option: StringName) -> void:
	match steps.pop_front():
		ALTAR when option == GIVE_FERVOR:
			fervor = 0
			reward = &"relic"
			steps.push_front(REWARD)
		ALTAR: fervor += ALTAR_FERVOR
		FATE when option == ASHES: steps = [STIGMA]
		FATE when option == PACT:
			is_bound = true
			steps.push_front(BARGAIN)
		FATE: pass
		STIGMA:
			stigmata[option] = marks.level_of(option)
			_begin_again()
		DOORS:
			door = option
			reward = door_rewards[option]
		_: marks.add(option)
	_open_step()


func _win() -> void:
	var chamber := night.chamber
	var is_first_try := defeats == 0
	fervor = mini(MOST_FERVOR, fervor + 1) if is_first_try else fervor >> 1
	if chamber.is_guardian:
		links += 1
		reward = &"relic"
	steps = [REWARD]
	if is_first_try and (chamber.door == &"cursed" or chamber.is_guardian and chamber.heat >= HOT):
		steps.append(SECOND_REWARD)
	if chamber.is_revenge:
		steps.append(ALTAR)
	var is_plain := not chamber.is_guardian and not chamber.is_revenge
	if is_first_try and is_plain and night.throws <= PLUNGE_THROWS and not Chamber.of(number + 1).is_guardian:
		steps.append(PLUNGE)
	if chamber.is_guardian and chamber.act >= ACT_OF_FATE:
		steps.append(FATE)
	steps.append(DOORS)
	_open_step()


## Back to the first night. Only the stigmata and the records stay.
func _begin_again() -> void:
	var fresh := Descent.new()
	for field: StringName in [&"number", &"links", &"fervor", &"defeats", &"door", &"reward", &"seen", &"steps", &"is_bound", &"night"]:
		set(field, fresh.get(field))
	marks = Marks.from_data({ levels = stigmata, lessons = fresh.marks.lessons })


## Rolls the options of the first step. They are kept, so closing the game does not bring others.
func _open_step() -> void:
	options = []
	if steps.is_empty():
		return
	match steps[0]:
		REWARD: _offer(reward, MORE_OPTIONS if defeats == 0 else OPTIONS)
		SECOND_REWARD: _offer(&"magic", OPTIONS)
		ALTAR: options = [GIVE_FERVOR, TAKE_FERVOR]
		PLUNGE:
			number += 1
			_offer(&"relic", MORE_OPTIONS)
		FATE: options = _fates()
		STIGMA:
			options = _open_scars()
			chance.shuffle(options)
			options = options.slice(0, MORE_OPTIONS)
		BARGAIN: options = _forbidden()
		DOORS: _go_down()


func _offer(kind: StringName, count: int) -> void:
	options = Offers.marks(kind, count, number, marks, seen, chance)
	seen.append(options)
	seen = seen.slice(-Offers.FRESH)


func _fates() -> Array[StringName]:
	var fates: Array[StringName] = [STAY]
	if _open_scars():
		fates.append(ASHES)
	if not is_bound and _forbidden():
		fates.append(PACT)
	return fates


## Marks that can become a stigma, or a stronger one.
func _open_scars() -> Array[StringName]:
	var open: Array[StringName] = []
	for mark in marks.owned():
		if mark.level > stigmata.get(mark.name, 0):
			open.append(mark.name)
	return open


## Evolutions that the player does not have, whatever they need.
func _forbidden() -> Array[StringName]:
	return Mark.all().filter(func(mark: StringName) -> bool:
		return Mark.named(mark).kind == Mark.Kind.EVOLUTION and not marks.level_of(mark))


func _go_down() -> void:
	number += 1
	defeats = 0
	night = null
	door = &""
	if number >= FIRST_DOORS and Chamber.of(number).has_doors():
		door_rewards = Offers.doors(number, fervor, marks, chance)
		options.assign(door_rewards.keys())
	else:
		reward = &"relic" if chance.roll() < RELIC_CHANCE else &"magic"
		steps = []


## The body after a defeat: it lost its lowest rows, and its hearts are hurt. One heart always stays.
func _wounded() -> Body:
	var body := night.body.copy()
	var hearts := body.hearts()
	for cell in body.hue.size():
		if not body.is_empty(cell) and body.hue[cell] != Body.HEART and Body.row_of(cell) + body.drop >= ROWS_LEFT - ROWS_LOST * defeats:
			body.clear([cell])
	for i in hearts.size():
		var heart := hearts[i]
		var life := body.life[heart] - defeats
		if defeats >= LAST_DEFEAT:
			life = mini(1, life)
			body.sewn[heart] = 0
		if life > 0 or i == hearts.size() - 1 and body.hearts().size() == 1:
			body.life[heart] = maxi(1, life)
		else:
			body.clear([heart])
	body.clear(body.loose())
	return body
