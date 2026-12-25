extends Card


func _init() -> void:
	cost = 6
	kind = ONCE


func play(night: Night) -> void:
	night.candles = night.candles_full
