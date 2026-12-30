class_name Marks
extends RefCounted
## All the power that the player has gained in a descent: the marks, and what the six magics have learned.

## A magic grows by what it kills. Every level needs eight times as much as the one before.
const FIRST_LESSON := 100.0
const DOUBLINGS := 3.0

## What each magic has learned.
var lessons := PackedFloat64Array([0, 0, 0, 0, 0, 0])

## In the order of [enum Mark.Kind], so that forms work on what evolutions reach.
var _owned: Array[Mark] = []


static func from_data(data: Dictionary) -> Marks:
	var marks := Marks.new()
	marks.lessons = data.lessons
	for mark: StringName in data.levels:
		if mark in Mark.all():      # it can be gone in a later version
			for i in data.levels[mark]:
				marks.add(mark)
	return marks


func to_data() -> Dictionary:
	var levels := {}
	for mark in _owned:
		levels[mark.name] = mark.level
	return { levels = levels, lessons = lessons }


func add(mark_name: StringName) -> void:
	var mark := _find(mark_name)
	if not mark:
		mark = Mark.named(mark_name)
		_owned.append(mark)
		_owned.sort_custom(func(a: Mark, b: Mark) -> bool:
			return a.kind < b.kind if a.kind != b.kind else String(a.name) < String(b.name))
	mark.level += 1


func owned() -> Array[Mark]:
	return _owned


func level_of(mark_name: StringName) -> int:
	var mark := _find(mark_name)
	return mark.level if mark else 0


func sum(gift: Mark.Gift) -> int:
	var total := 0
	for mark in _owned:
		total += mark.gives.get(gift, 0) * mark.level
	return total


## The level of a magic. There is no last one.
func power_of(hue: int) -> int:
	return floori(log(lessons[hue] / FIRST_LESSON + 1) / log(2.0) / DOUBLINGS + 1e-9)


func strongest_magic() -> int:
	var best := Magic.FIRE as int
	for hue in Magic.NAMES.size():
		if power_of(hue) > power_of(best):
			best = hue
	return best


## The magics that grew by this, with their new levels.
func learn(more: PackedFloat64Array) -> Dictionary[int, int]:
	var grown: Dictionary[int, int] = {}
	for hue in more.size():
		var before := power_of(hue)
		lessons[hue] += more[hue]
		if power_of(hue) > before:
			grown[hue] = power_of(hue)
	return grown


## The form that this magic has, or null.
func form_of(hue: int) -> Mark:
	for mark in _owned:
		if mark.kind == Mark.Kind.FORM and mark.magic == hue:
			return mark
	return null


func _find(mark_name: StringName) -> Mark:
	for mark in _owned:
		if mark.name == mark_name:
			return mark
	return null
