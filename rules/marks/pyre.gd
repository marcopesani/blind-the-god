extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.FIRE


func reach(body: Body, burst: Cast.Burst, power: int, _reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.FIRE:
		return []
	@warning_ignore("integer_division")
	return body.within(burst.cells, 2 + (power + 1) / 2)
