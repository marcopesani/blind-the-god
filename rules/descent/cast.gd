class_name Cast
extends RefCounted
## Everything that a throw or an aimed card will do in the descent, wave by wave. [method DescentNight.plan]
## makes it and changes nothing, and [method DescentNight.land] plays it out.

const NO_LIMIT := 1 << 30

## One magic that goes off.
class Burst:
	var hue: int
	var cells: PackedInt32Array
	## Its own eyes are still alive when it goes off, and die with it: rot, and hearts that explode.
	var is_fresh := false

	func _init(colour: int, from: PackedInt32Array, fresh := false) -> void:
		hue = colour
		cells = from
		is_fresh = fresh


## All that happens at the same time.
class Wave:
	## The magics that go off. The first wave has none: there the thrown eye or the card does its work.
	var bursts: Array[Burst] = []
	var killed := PackedInt32Array()
	var hurt := PackedInt32Array()
	## How many hits each heart of [member hurt] took.
	var hits := PackedInt32Array()
	var slain := PackedInt32Array()
	## Become rot, and go off in the next wave.
	var turned := PackedInt32Array()


## Corners of the way that it flies. Only the cannon when nothing flies.
var points: PackedVector2Array = [Board.CANNON]
## Where the thrown eye stops. [constant Body.NOWHERE] when no eye is thrown.
var cell := Body.NOWHERE
var hue := Magic.NONE
## Costs no candle.
var is_free := false
## The player is in a rage: the chain is longer and catches fire sooner.
var is_raging := false
var is_deep := false
## The chain goes on no more often than this.
var most_links := NO_LIMIT

var waves: Array[Wave] = []
## The body after all this. For a throw without a burst, with the new eye in it.
var body: Body
## Eyes that take the colour of an eye that did not burst.
var stained := PackedInt32Array()
## Eyes and scars that magic or the first burst killed.
var killed := 0
var slain := PackedInt32Array()
## Hits on hearts.
var wounds := 0
## Cut loose, or fallen with the last of the body.
var fallen := PackedInt32Array()
## Too little was left, so the whole body came down.
var has_collapsed := false
var relit := 0
## What each magic learned.
var lessons := PackedFloat64Array([0, 0, 0, 0, 0, 0])


func is_stuck() -> bool:
	return waves.is_empty()


func has_bounced() -> bool:
	return points.size() > 3


## How many times the chain went on.
func links() -> int:
	var count := 0
	for wave in waves:
		count += int(not wave.bursts.is_empty())
	return count


func total() -> int:
	return killed + fallen.size()
