extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.FROST


func on_burst(chain: Chain, burst: Cast.Burst) -> void:
	chain.left += int(burst.hue == magic)
