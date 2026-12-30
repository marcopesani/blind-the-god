class_name Card
extends RefCounted
## One card of the deck. Each card is a script in rules/cards/, and the file name is its name.

## Works at once.
const SPELL := &"spell"
## Aimed or sent like a throw. It is paid for when it lands.
const SHOT := &"shot"
## Raises a power until the night ends, and draws a card. It does not come back this night.
const RITE := &"rite"
## A spell that works one time in a night.
const ONCE := &"once"

const FOLDER := "res://rules/cards/"

var name: StringName
## In blood.
var cost: int
var kind: StringName


static func named(card_name: StringName) -> Card:
	var card: Card = load(FOLDER + card_name + ".gd").new()
	card.name = card_name
	return card


## The names of all cards that exist, always in the same order.
static func all() -> Array[StringName]:
	return names_in(FOLDER)


## The names of all scripts in this folder, always in the same order.
static func names_in(folder: String) -> Array[StringName]:
	var names: Array[StringName] = []
	for file in ResourceLoader.list_directory(folder):
		if file.get_extension() == "gd":
			names.append(StringName(file.get_basename()))
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return names


## Rests when used, and goes back into the deck when the god moves.
func comes_back() -> bool:
	return kind == SPELL or kind == SHOT


## For a [constant SHOT]: all that it would do when it is thrown this way. Changes nothing.
func plan(_night: Night, _dir: Vector2) -> Shot:
	return null


## The same in the descent. It fills in the cast with the magic that it sets off.
func cast(_night: DescentNight, _angle: float) -> Cast:
	return null


## For the other kinds: what happens at once. A rite raises its own power without this.
func play(_night: Vigil) -> void:
	pass
