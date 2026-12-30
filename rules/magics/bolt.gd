extends Magic


func strikes(board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	return board.way_to_heart(cells, cells.size() + 3 * power)


func reach(body: Body, cells: PackedInt32Array, power: int) -> PackedInt32Array:
	return body.way_to_heart(cells, reach_of(cells.size(), power), [])


## How many eyes long the bolt is.
static func reach_of(count: int, power: int) -> int:
	return mini(count, 8) + 3 * power
