extends Magic


func strikes(board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	return board.below(cells, 2 + power)
