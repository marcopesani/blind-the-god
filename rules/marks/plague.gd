extends Mark


func _init() -> void:
	can_grow = false
	kind = Kind.EVOLUTION
	needs = { Magic.ROT: 2, Magic.ACID: 1 }


func reach_from_rot(body: Body, cell: int) -> PackedInt32Array:
	return PackedInt32Array(Array(body.around(cell)).filter(func(at: int) -> bool:
		return Body.row_of(at) > Body.row_of(cell) and not body.is_empty(at) and body.hue[at] != Body.HEART))
