extends Magic


func strikes(board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	return board.way_to_heart(cells, cells.size() + 3 * power)
