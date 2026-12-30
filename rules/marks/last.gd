extends Mark


func links(night: DescentNight, _cast: Cast) -> int:
	return 4 * level if night.candles == 1 else 0
