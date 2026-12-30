extends Card


func _init() -> void:
	cost = 6
	kind = ONCE


func play(night: Vigil) -> void:
	night.candles = night.candles_full
