extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.ROT
	gives = { Gift.SWARM: 1 }
