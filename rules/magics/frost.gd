extends Magic


func relights(cells: Array[Vector2i], power: int) -> int:
	return cells.size() - 2 + power
