extends Card


func _init() -> void:
	cost = 0
	kind = SPELL


func play(night: Vigil) -> void:
	night.bleed(6)
