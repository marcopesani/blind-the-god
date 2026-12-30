extends Magic


func strikes(board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	return board.around(cells, 1 + power)


func reach(body: Body, cells: PackedInt32Array, power: int) -> PackedInt32Array:
	@warning_ignore("integer_division")
	return body.within(cells, 1 + (power + 1) / 2)
