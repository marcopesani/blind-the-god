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


func cast(night: DescentNight, angle: float) -> Cast:
	const HALF_WIDTH := 0.55
	const WIDER := 0.2
	var shot := night.new_cast()
	shot.points.append(Board.CANNON + Vector2(cos(angle), -sin(angle)) * Body.line_length(angle))
	var strength := night.marks.sum(Mark.Gift.NAIL)
	Chain.new(night, shot).hit(night.body.on_line(angle, HALF_WIDTH + WIDER * strength), 1 + strength)
	return shot
