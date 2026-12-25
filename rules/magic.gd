class_name Magic
extends RefCounted
## What each colour does when it bursts. A rite of the same name raises its power.

enum { NONE = -1, FIRE, ACID, FROST, BOLT, ROT, VOID }

## In the order of the colours. These are also the names of the rites.
const NAMES: Array[StringName] = [&"fire", &"acid", &"frost", &"bolt", &"rot", &"void"]


## Everything that the burst destroys. The first cell is the thrown eye.
static func strikes(hue: int, board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	match hue:
		FIRE:
			return board.around(cells, 1 + power)
		ACID:
			return board.below(cells, 2 + power)
		BOLT:
			return board.way_to_heart(cells, cells.size() + 3 * power)
		VOID:
			var row := cells[0].y
			return board.eyes.values().filter(func(eye: Eye) -> bool:
				return eye.cell.y <= row and eye.cell.y >= row - power)
	return []


## Everything that turns to rot.
static func turns(hue: int, board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	return board.around(cells, 1 + power) if hue == ROT else [] as Array[Eye]


## Candles that light up again.
static func relights(hue: int, cells: Array[Vector2i], power: int) -> int:
	return cells.size() - 2 + power if hue == FROST else 0
