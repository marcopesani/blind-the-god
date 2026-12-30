extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.VOID


func reach(body: Body, burst: Cast.Burst, _power: int, _reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.VOID:
		return []
	return body.row(Body.row_of(burst.cells[0]) + 1)
