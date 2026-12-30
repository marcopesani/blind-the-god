extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.ACID


func reach(body: Body, burst: Cast.Burst, _power: int, reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.ACID:
		return []
	var more := PackedInt32Array()
	for cell in reached:
		for way in 2:      # to the left and to the right
			var beside := body.step(cell, way)
			if beside != Body.NOWHERE:
				more.append(beside)
	return more
