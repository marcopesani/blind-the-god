extends Mark


func _init() -> void:
	can_grow = false
	first_night = 7


func kindling(night: DescentNight) -> int:
	return int(night.candles == night.candles_full)
