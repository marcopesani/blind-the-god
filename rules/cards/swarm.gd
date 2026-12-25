extends Card


func _init() -> void:
	cost = 10
	kind = SHOT


## Flies eat the eight lowest eyes.
func plan(night: Night, _dir: Vector2) -> Shot:
	var lowest: Array[Eye] = []
	for row in range(Board.LIMIT, -1, -1):
		for eye: Eye in night.board.eyes.values():
			if eye.cell.y == row and not eye.is_heart() and lowest.size() < 8:
				lowest.append(eye)
	var shot := Shot.new()
	shot.free = true
	return night.foresee(shot, lowest)
