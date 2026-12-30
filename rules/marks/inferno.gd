extends Mark


func _init() -> void:
	can_grow = false
	kind = Kind.EVOLUTION
	needs = { Magic.FIRE: 2, Magic.VOID: 1 }


func reach(body: Body, burst: Cast.Burst, _power: int, _reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.FIRE:
		return []
	var more := PackedInt32Array()
	var rows: Dictionary[int, bool] = {}
	for cell in burst.cells:
		rows[Body.row_of(cell)] = true
	for row in rows:
		more.append_array(body.row(row))
	return more
