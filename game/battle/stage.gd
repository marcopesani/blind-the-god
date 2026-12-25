class_name Stage
extends Node2D
## The table of the battle: where things stand. Here one eye is always [constant EYE] wide,
## and the whole stage is scaled to fit the phone.

const EYE := 100.0
const WIDTH := Board.COLS * EYE
const WIRE := (Board.LIMIT * Board.ROW_HEIGHT + 0.134) * EYE
const ALTAR := (Board.LIMIT * Board.ROW_HEIGHT + 2.24) * EYE
## Where things rest on the stone.
const STONE := ALTAR + 0.1 * EYE
const HEIGHT := STONE + 0.28 * EYE
## An eye does not grow past this on a wide screen, in canvas units.
const BIGGEST_EYE := 172.0


## From the units of the rules.
static func at(point: Vector2) -> Vector2:
	return point * EYE


## Fills this part of the screen as well as it can. What is left goes mostly above.
func fit(room: Rect2) -> void:
	scale = Vector2.ONE * minf(minf(room.size.x / WIDTH, room.size.y / HEIGHT), BIGGEST_EYE / EYE)
	position = room.position + (room.size - Vector2(WIDTH, HEIGHT) * scale) * Vector2(0.5, 0.7)
