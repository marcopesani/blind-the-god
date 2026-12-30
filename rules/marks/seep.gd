extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.ACID


func reach(body: Body, burst: Cast.Burst, power: int, _reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.ACID:
		return []
	var more := PackedInt32Array()
	for cell in burst.cells:
		for step in 3 + power:
			more.append_array(body.straight(cell, -1 - step))
	return more
