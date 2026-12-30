extends Mark


const RICH := 20
const DRINK := 8


func links(night: DescentNight, _cast: Cast) -> int:
	return 2 * level if night.blood >= RICH else 0


func on_landed(night: DescentNight, cast: Cast) -> void:
	if not cast.is_stuck() and night.blood >= RICH:
		night.blood -= DRINK
