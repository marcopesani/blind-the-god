extends Mark


func _init() -> void:
	kind = Kind.FORM
	can_grow = false
	magic = Magic.ROT


func on_burst(chain: Chain, burst: Cast.Burst) -> void:
	if burst.hue == magic:
		for heart in chain.body.hearts().slice(-3):
			chain.strike_heart(heart, 1)
