extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.FROST


func reach(body: Body, burst: Cast.Burst, _power: int, _reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.FROST:
		return []
	var more := PackedInt32Array()
	for cell in burst.cells.slice(0, 2):
		more.append_array(body.row(Body.row_of(cell)))
	return more
