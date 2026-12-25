extends Magic


func strikes(board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	return board.around(cells, 1 + power)
