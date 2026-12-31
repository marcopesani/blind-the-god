class_name Mark
extends RefCounted
## Something that the player keeps for the whole descent. Each mark is a script in rules/marks/, and the file
## name is its name. Most marks only fill in [member gives]. The others override one of the methods below.

## In the order in which their work is added to a magic. A spell helps every magic, and a tool helps the hands.
enum Kind { EVOLUTION, FORM, RELIC, SPELL, TOOL }

## What a mark can give, for each time that the player has it.
enum Gift {
	CANDLES,
	## The chain can go on once more.
	LINKS,
	## Fewer eyes of a colour are needed to light its magic.
	KINDLING,
	## Fewer eyes are needed for a group.
	PAIRS,
	## Eyes from which a magic goes off when a chain lights it.
	SOURCES,
	## Times that a dead chain starts again.
	ECHOES,
	## Quarters of rage more for every eye that dies.
	RAGE,
	## Rage is full when the night starts.
	READY_RAGE,
	## Blood for every eye that falls.
	THIRST,
	DISCOUNT,
	## Fifths of an eye that the nail is wider, and its extra hits on hearts.
	NAIL,
	## Groups of four eyes that the flies eat more.
	FLIES,
	## Throws without a burst that make the next chain longer.
	PATIENCE,
	## Sewn eyes match like the others.
	SCISSORS,
	## Scars count as fire.
	SALT,
	## Times that rot spreads as far again.
	SWARM,
	## Eyes of the body take the colour of the strongest magic.
	DYE,
	## Every throw goes off a second time as in a mirror.
	TWIN,
	EXPLODING_HEARTS,
	## Groups around a thrown eye that does not burst take its colour.
	STAIN,
}

const FOLDER := "res://rules/marks/"

var name: StringName
var kind := Kind.RELIC
## How many times the player has it.
var level := 0
## Having it more than once does more.
var can_grow := true
## Not offered before this night.
var first_night := 1
## The magic that a form changes. A magic has one form only.
var magic := Magic.NONE
## Levels of magics that an evolution needs.
var needs: Dictionary[int, int] = {}
var gives: Dictionary[Gift, int] = {}


static func named(mark_name: StringName) -> Mark:
	var mark: Mark = load(FOLDER + mark_name + ".gd").new()
	mark.name = mark_name
	return mark


## The names of all marks that exist, always in the same order.
static func all() -> Array[StringName]:
	return Card.names_in(FOLDER)


## How much longer the chain of this throw gets.
func links(_night: DescentNight, _cast: Cast) -> int:
	return 0


## How many eyes fewer are needed to light a magic in the chain of this throw.
func kindling(_night: DescentNight) -> int:
	return 0


## More magics that go off together with the group that the player made.
func more_bursts(_group: Cast.Burst) -> Array[Cast.Burst]:
	return []


## More cells that this magic reaches. [param reached] is what it reaches already.
func reach(_body: Body, _burst: Cast.Burst, _power: int, _reached: PackedInt32Array) -> PackedInt32Array:
	return []


## The hits of this magic on a heart are multiplied by this.
func force(_hue: int) -> int:
	return 1


## More cells that die because this one became rot.
func reach_from_rot(_body: Body, _cell: int) -> PackedInt32Array:
	return []


## A magic went off in the chain.
func on_burst(_chain: Chain, _burst: Cast.Burst) -> void:
	pass


## These eyes are about to die by magic.
func on_killed(_chain: Chain, _cells: PackedInt32Array) -> void:
	pass


## The chain is over, and what was loose has fallen.
func on_end(_chain: Chain) -> void:
	pass


## A throw has landed.
func on_landed(_night: DescentNight, _cast: Cast) -> void:
	pass
