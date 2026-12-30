class_name Magic
extends RefCounted
## What a colour does when it bursts. Each colour is a script in rules/magics/ that overrides
## one of these. A rite of the same name raises its power.

enum { NONE = -1, FIRE, ACID, FROST, BOLT, ROT, VOID }

## In the order of the colours: later nights add the next one.
const NAMES: Array[StringName] = [&"fire", &"acid", &"frost", &"bolt", &"rot", &"void"]


static func of(hue: int) -> Magic:
	return load("res://rules/magics/%s.gd" % NAMES[hue]).new()


## Everything that the burst destroys. The first cell is the thrown eye.
func strikes(_board: Board, _cells: Array[Vector2i], _power: int) -> Array[Eye]:
	return []


## Everything that turns to rot.
func turns(_board: Board, _cells: Array[Vector2i], _power: int) -> Array[Eye]:
	return []


## Candles that light up again.
func relights(_cells: Array[Vector2i], _power: int) -> int:
	return 0


#region In the descent, where cells are the numbers of a [Body]

## Everything that the burst kills or hits.
func reach(_body: Body, _cells: PackedInt32Array, _power: int) -> PackedInt32Array:
	return []


## Everything that becomes rot. [param times] makes it spread further.
func infects(_body: Body, _cells: PackedInt32Array, _power: int, _times: int) -> PackedInt32Array:
	return []


## Candles that light up again.
func kindles(_count: int, _power: int) -> int:
	return 0

#endregion
