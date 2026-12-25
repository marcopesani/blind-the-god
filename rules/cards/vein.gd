extends Card


func _init() -> void:
	cost = 0
	kind = SPELL


func play(night: Night) -> void:
	night.bleed(6)
