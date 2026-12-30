extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.BOLT


func force(hue: int) -> int:
	return 2 if hue == magic else 1
