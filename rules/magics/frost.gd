extends Magic


func relights(cells: Array[Vector2i], power: int) -> int:
	return cells.size() - 2 + power


## Splinters fly from the first eyes in all six ways, also over gaps.
func reach(body: Body, cells: PackedInt32Array, power: int) -> PackedInt32Array:
	var reached := PackedInt32Array()
	@warning_ignore("integer_division")
	for cell in cells.slice(0, 2 + power / 2):
		for way in Body.WAYS:
			var at := cell
			for step in 1 + power:
				at = body.step(at, way)
				if at == Body.NOWHERE:
					break
				reached.append(at)
	return reached


func kindles(count: int, power: int) -> int:
	return clampi(count - 2, 0, 3) + power
