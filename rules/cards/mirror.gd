extends Card


func _init() -> void:
	cost = 6
	kind = SHOT


## An eye that matches every colour that it touches. If nothing bursts, it takes the first of them.
func plan(night: Night, dir: Vector2) -> Shot:
	var shot := night.fly(dir)
	var colours: Array[int] = []
	colours.assign(night.board.eyes_beside(shot.cell).filter(func(eye: Eye) -> bool: return eye.is_open()) \
			.map(func(eye: Eye) -> int: return eye.hue))
	if colours:
		shot.hue = colours[0]
	return night.match_eyes(shot, colours)
