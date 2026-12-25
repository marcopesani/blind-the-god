extends Card


func _init() -> void:
	cost = 4
	kind = RITE


func play(night: Night) -> void:
	night.candles_full += 1
	night.candles += 1
