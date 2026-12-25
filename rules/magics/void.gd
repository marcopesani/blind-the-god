extends Magic


func strikes(board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	var row := cells[0].y
	return board.eyes.values().filter(func(eye: Eye) -> bool:
		return eye.cell.y <= row and eye.cell.y >= row - power)
