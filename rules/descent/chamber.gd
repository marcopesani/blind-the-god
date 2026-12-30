class_name Chamber
extends RefCounted
## What waits at one night of the descent: how long the body is, its colours, and the rules that the god adds.
## The same night behind the same door is always the same.

const NIGHTS_IN_ACT := 7
## The night of an act that brings back an old guardian, the special night, and the guardian's own. They count from 0.
const REVENGE := 3
const SPECIAL := 5
const GUARDIAN := 6
const SHORTEST := 6
const LONGEST := 700
## Rows of the body in each act. After the last one every act adds [constant MORE_ROWS].
const ROWS: Array[int] = [13, 24, 42, 72, 115, 170, 240]
const MORE_ROWS := 90
## How long the body is through the nights of an act.
const CURVE: Array[float] = [0.8, 0.85, 0.92, 1.0, 1.08, 1.15, 1.35]
const COLOURS: Array[int] = [3, 3, 4, 4, 4, 5, 5]
## What fervour adds to the length of the body.
const ROWS_PER_HEAT := 0.12

## Rules of the god: sewn eyes, caged hearts, scars, a body that grows fast, and a god that comes down fast.
const RULES: Array[StringName] = [&"sewn", &"cage", &"scar", &"grow", &"lean"]
const RULES_OF_ACTS: Array[Array] = [[], [&"sewn"], [&"sewn", &"cage"], [&"scar"], [&"grow", &"sewn"], [&"lean", &"cage"],
		[&"scar", &"lean", &"sewn"]]
const RULES_LATER := 3

## Special nights: rage at every throw, every eye is golden, only two colours, hearts that explode.
const SPECIALS: Array[StringName] = [&"frenzy", &"mirrors", &"mono", &"hearts"]

## Doors: what the player can choose before a night. No door is the same as "flesh".
const DOORS: Array[StringName] = [&"flesh", &"cursed", &"feast", &"bone"]

var number: int
## The night that shaped this body: an older one when a guardian comes back.
var origin: int
var act: int
## Rows, before fervour makes the body longer.
var length: int
var hues: int
var rules: Array[StringName] = []
var door := &""
## One of [constant SPECIALS], or empty.
var special := &""
var is_guardian := false
var is_revenge := false
## Fervour that works in this night.
var heat := 0
## A relic paints one eye in five with this colour.
var dye := Magic.NONE


static func of(night: int, chosen_door := &"") -> Chamber:
	var chamber := Chamber.new()
	@warning_ignore("integer_division")
	var act_of_night := (night - 1) / NIGHTS_IN_ACT
	if step_of(night) == REVENGE and act_of_night > 0:
		chamber._shape(4 if act_of_night == 1 else (act_of_night - 1) * NIGHTS_IN_ACT)
		chamber.is_revenge = true
		chamber.is_guardian = false
	else:
		chamber._shape(night)
		if chamber.has_doors():
			chamber._open(chosen_door)
	chamber.number = night
	return chamber


static func step_of(night: int) -> int:
	return (night - 1) % NIGHTS_IN_ACT


## A plain night can be reached through different doors.
func has_doors() -> bool:
	return not is_guardian and not is_revenge and not special


func has(rule: StringName) -> bool:
	return rule in rules


func rows() -> int:
	return roundi(length * (1 + heat * ROWS_PER_HEAT))


func _shape(night: int) -> void:
	origin = night
	@warning_ignore("integer_division")
	act = (night - 1) / NIGHTS_IN_ACT
	var step := step_of(night)
	var base := ROWS[act] if act < ROWS.size() else ROWS[-1] + MORE_ROWS * (act - ROWS.size() + 1)
	length = clampi(roundi(base * CURVE[step]), SHORTEST, LONGEST)
	hues = mini(Magic.NAMES.size(), COLOURS[mini(night - 1, COLOURS.size() - 1)] + int(act > 1))
	rules.assign(_rules_of(act))
	is_guardian = step == GUARDIAN
	if step == SPECIAL:
		special = SPECIALS[act % SPECIALS.size()]
	if special == &"mono":
		hues = 2


func _open(chosen: StringName) -> void:
	door = chosen
	match door:
		&"feast":
			hues = maxi(3, hues - 2)
			length = roundi(length * 1.2)
		&"bone": length = maxi(9, roundi(length * 0.55))
		&"cursed":
			length = roundi(length * 1.15)
			var others := RULES.filter(func(rule: StringName) -> bool: return not has(rule))
			Dice.new(origin * 53).shuffle(others)
			rules.append(others[0])


static func _rules_of(act_number: int) -> Array:
	if act_number < RULES_OF_ACTS.size():
		return RULES_OF_ACTS[act_number]
	var pool := RULES.duplicate()
	Dice.new(act_number * 977).shuffle(pool)
	return pool.slice(0, RULES_LATER)
