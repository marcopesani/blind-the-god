extends Magic


func turns(board: Board, cells: Array[Vector2i], power: int) -> Array[Eye]:
	return board.around(cells, 1 + power)


func infects(body: Body, cells: PackedInt32Array, power: int, times: int) -> PackedInt32Array:
	return PackedInt32Array(Array(body.within(cells, 1).slice(0, (5 + 3 * power) * times)).filter(body.is_eye))
