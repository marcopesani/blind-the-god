extends Mark


func _init() -> void:
	can_grow = false
	kind = Kind.EVOLUTION
	needs = { Magic.VOID: 2, Magic.BOLT: 1 }


func reach(body: Body, burst: Cast.Burst, _power: int, _reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.VOID:
		return []
	const HIGHEST := 30
	var heart := body.hue.find(Body.HEART)
	if heart < 0 or Body.row_of(burst.cells[0]) - Body.row_of(heart) >= HIGHEST:
		return []
	return body.row(Body.row_of(heart))
