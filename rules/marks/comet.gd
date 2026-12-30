extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.FIRE


func reach(body: Body, burst: Cast.Burst, _power: int, _reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.FIRE:
		return []
	var top := burst.cells[0]
	for cell in burst.cells:
		top = mini(top, cell)
	var more := PackedInt32Array()
	for ember: int in [1, 2]:
		var to := Body.cell_at(maxi(0, Body.row_of(top) - 6 * ember), (Body.column_of(top) * 3 + ember * 4) % 8)
		more.append(to)
		more.append_array(body.around(to))
	return more
