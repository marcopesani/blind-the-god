class_name Card
extends RefCounted
## One card of the deck, and the table of all cards. Costs are in blood.

## Works at once.
const SPELL := &"spell"
## Aimed or sent like a throw. It is paid for when it lands.
const SHOT := &"shot"
## Raises a power until the night ends, and draws a card. It does not come back this night.
const RITE := &"rite"
## A spell that works one time in a night.
const ONCE := &"once"

const COSTS: Dictionary[StringName, int] = {
	&"fire": 5, &"acid": 4, &"frost": 3, &"bolt": 4, &"rot": 3, &"void": 5,
	&"thirst": 3, &"needle": 4, &"tallow": 4,
	&"vein": 0, &"nail": 8, &"mirror": 6, &"swarm": 10,
	&"bone": 1, &"door": 8, &"dark": 6,
}
const KINDS: Dictionary[StringName, StringName] = {
	&"fire": RITE, &"acid": RITE, &"frost": RITE, &"bolt": RITE, &"rot": RITE, &"void": RITE,
	&"thirst": RITE, &"needle": RITE, &"tallow": RITE,
	&"vein": SPELL, &"nail": SHOT, &"mirror": SHOT, &"swarm": SHOT,
	&"bone": SPELL, &"door": ONCE, &"dark": ONCE,
}

var name: StringName


func _init(card_name: StringName) -> void:
	name = card_name


func kind() -> StringName:
	return KINDS[name]


## Rests when used, and goes back into the deck when the god moves.
func comes_back() -> bool:
	return kind() == SPELL or kind() == SHOT
