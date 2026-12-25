extends Card


func _init() -> void:
	cost = 8
	kind = SHOT


## Goes straight through until the wall or the roof.
func plan(night: Night, dir: Vector2) -> Shot:
	var board := night.board
	var reach := minf(board.distance_to_wall(Board.CANNON, dir), board.distance_to_roof(Board.CANNON, dir))
	var shot := Shot.new()
	shot.points.append(Board.CANNON + dir * reach)
	var hits: Array[Eye] = board.eyes.values().filter(func(eye: Eye) -> bool:
		var offset := board.centre(eye.cell) - Board.CANNON
		var along := offset.dot(dir)
		return along > 0 and along < reach + 0.5 and absf(offset.cross(dir)) < 0.55)
	return night.foresee(shot, hits)
