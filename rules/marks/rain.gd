extends Mark


const FALLS := 20


func links(night: DescentNight, _cast: Cast) -> int:
	return 3 * level if night.last_falls >= FALLS else 0
