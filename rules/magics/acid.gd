extends Magic


func strikes(board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	return board.below(cells, 2 + power)


func reach(body: Body, cells: PackedInt32Array, power: int) -> PackedInt32Array:
	var reached := PackedInt32Array()
	for cell in cells:
		for step in 2 + power:
			reached.append_array(body.straight(cell, step + 1))
	return reached
