extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.BOLT


func reach(body: Body, burst: Cast.Burst, _power: int, reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.BOLT:
		return []
	var more := PackedInt32Array()
	for cell in reached:
		more.append_array(body.around(cell))
	return more
