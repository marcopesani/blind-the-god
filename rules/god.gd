class_name God
extends RefCounted
## The god's turn. It leans one row closer, and every living heart grows new eyes around itself.
## The move that it announced comes on top.


static func moves_of(night: int) -> Array[StringName]:
	match night:
		1: return [&"lean"]
		2: return [&"grow", &"lean"]
		3: return [&"grow", &"sew"]
		4: return [&"grow", &"sew", &"drink"]
	return [&"grow", &"sew", &"drink", &"lunge"]


static func act(night: Night, chance: Dice) -> Turn:
	var turn := Turn.new()
	if night.barred > 0:
		night.barred -= 1
		turn.move = &"barred"
		return turn
	turn.move = night.intent
	night.board.drop += 1
	turn.eyes = _grow(night, chance, 3)
	match turn.move:
		&"grow": turn.eyes.append_array(_grow(night, chance, 5))
		&"sew": turn.eyes.append_array(_sew(night.board, chance, 5))
		&"drink": night.blood /= 2
		&"lunge": night.board.drop += 1
	var moves := moves_of(night.number)
	night.intent = moves[chance.below(moves.size())]
	return turn


## New eyes in the free cells around each heart, at most this many for each.
static func _grow(night: Night, chance: Dice, most: int) -> Array[Eye]:
	var board := night.board
	var grown: Array[Eye] = []
	for heart in board.hearts():
		var free: Dictionary[Vector2i, bool] = {}
		for bed: Eye in [heart] + board.eyes_beside(heart.cell):
			for cell in Board.neighbours(bed.cell):
				if cell.y + board.drop < Board.LIMIT - 2 and not board.eyes.has(cell):
					free[cell] = true
		for cell: Vector2i in free.keys().slice(0, most):
			var eye := Eye.new(cell, chance.below(night.hues))
			board.add(eye)
			grown.append(eye)
	return grown


static func _sew(board: Board, chance: Dice, most: int) -> Array[Eye]:
	var open := board.open_eyes()
	var chosen: Array[Eye] = []
	while chosen.size() < most and not open.is_empty():
		chosen.append(open.pop_at(chance.below(open.size())))
	for eye in chosen:
		eye.sewn = true
	return chosen
