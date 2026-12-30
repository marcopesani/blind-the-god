extends Magic


func strikes(board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	var row := cells[0].y
	return board.eyes.values().filter(func(eye: Eye) -> bool:
		return eye.cell.y <= row and eye.cell.y >= row - power)


func reach(body: Body, cells: PackedInt32Array, power: int) -> PackedInt32Array:
	var last := Body.row_of(cells[0])
	var reached := PackedInt32Array()
	for row in range(last - power, last + 1):
		reached.append_array(body.row(row))
	return reached
