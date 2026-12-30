class_name Content
## What the player reads and sees for each thing in the rules. One file for each, with the same name
## as in the rules. The rules never look in here.

## Nights that each place lasts. Then the next one comes, and after the last the first.
const NIGHTS_IN_PLACE := 3


static func card(name: StringName) -> CardFace:
	return load("res://content/cards/%s.tres" % name)


## The eye of a colour from [Magic].
static func eye(hue: int) -> EyeFace:
	return load("res://content/eyes/%s.tres" % Magic.NAMES[hue])


## The name of this colour's magic. With its rite at work, the name of the rite.
static func magic_title(hue: int, power: int) -> String:
	return card(Magic.NAMES[hue]).title if power else eye(hue).title


## A move of the god, or "barred".
static func move(name: StringName) -> MoveFace:
	return load("res://content/moves/%s.tres" % name)


## A mark of the descent.
static func mark(name: StringName) -> TabletFace:
	return load("res://content/marks/%s.tres" % name)


## A door, a side of the altar, or what is special about a night of the descent.
static func tablet(name: StringName) -> TabletFace:
	return load("res://content/tablets/%s.tres" % name)


static func kind_of(of: Mark) -> String:
	const KINDS: Dictionary[Mark.Kind, String] = {
		Mark.Kind.EVOLUTION: "Evolution", Mark.Kind.RELIC: "Relic", Mark.Kind.SPELL: "Spell", Mark.Kind.TOOL: "Tool",
	}
	return KINDS[of.kind] if of.kind in KINDS else "Form of " + eye(of.magic).title.to_lower()


## What to say before this night. Nights without news of their own get one of the whispers.
static func news(night: int) -> NightNews:
	var path := "res://content/nights/%d.tres" % night
	if ResourceLoader.exists(path):
		return load(path)
	var whispers: NightNews = load("res://content/nights/whispers.tres")
	var whisper := NightNews.new()
	whisper.lines = [whispers.lines[night % whispers.lines.size()]]
	whisper.icons = whispers.icons
	return whisper


## Places are numbered from 1.
static func place(night: int) -> Place:
	var count := ResourceLoader.list_directory("res://content/places/").size()
	@warning_ignore("integer_division")
	return load("res://content/places/%d.tres" % ((night - 1) / NIGHTS_IN_PLACE % count + 1))


static func roman(number: int) -> String:
	const SIGNS: Dictionary[int, String] = {
		100: "C", 90: "XC", 50: "L", 40: "XL", 10: "X", 9: "IX", 5: "V", 4: "IV", 1: "I",
	}
	var written := ""
	for value in SIGNS:
		@warning_ignore("integer_division")
		written += SIGNS[value].repeat(number / value)
		number %= value
	return written
