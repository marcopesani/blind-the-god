extends Mark


const MEAL := 60


func on_landed(night: DescentNight, cast: Cast) -> void:
	night.eaten += cast.total()
	if night.eaten >= MEAL:
		night.eaten = 0
		night.relight(level)
