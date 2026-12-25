class_name Layout
extends RefCounted
## The board that each night starts with. A night always has the same one.


static func hues_of(night: int) -> int:
	return [3, 4, 5, 5][night - 1] if night <= 4 else 6


static func build(night: int, dice: Dice) -> Board:
	var board := Board.new()
	_hang_eyes(board, night, dice)
	board.remove(board.loose_eyes())
	_bury_hearts(board, night, dice)
	return board


static func _hang_eyes(board: Board, night: int, dice: Dice) -> void:
	@warning_ignore("integer_division")
	var rows := mini(9, 5 + night / 2)
	var sewn_share := 0.0 if night < 3 else minf(0.16, 0.05 + night * 0.01)
	for row in rows:
		for column in Board.width(row):
			var cell := Vector2i(column, row)
			if not _is_in_shape(night, board.centre(cell).x, row, rows):
				continue
			var placed := board.eyes_beside(cell)
			var kin := floori(dice.roll() * placed.size() * 2.1)      # about half take the colour of a neighbour
			var hue := placed[kin].hue if kin < placed.size() else dice.below(hues_of(night))
			board.add(Eye.new(cell, hue, dice.roll() < sewn_share))


## Six shapes of the hanging mass, one after the other.
static func _is_in_shape(night: int, x: float, row: int, rows: int) -> bool:
	var side := absf(x / Board.COLS * 2 - 1)      # 0 at the middle, 1 at the walls
	var depth := row / (rows - 1.0)      # 0 at the roof, 1 at the lowest row
	match (night - 1) % 6:
		0: return depth <= 1.05 - side * 0.6      # tongue
		1: return depth <= 0.45 + side * 0.6      # arch
		2: return depth < 0.45 or floori(x / 1.5) % 2 == 0      # teeth
		4: return Vector2(side - 0.45, (depth - 0.7) * 0.9).length() > 0.22      # sockets
		5: return depth < 0.4 or row % 2 == 0 or side < 0.2 or side > 0.75      # ribs
	return true      # slab


static func _bury_hearts(board: Board, night: int, dice: Dice) -> void:
	var count := 1 + int(night >= 2) + int(night >= 6) + int(night >= 11)
	@warning_ignore("integer_division")
	var caged := mini(count, night / 3)
	@warning_ignore("integer_division")
	var life := mini(5, 3 + night / 4)      # more than one nail can take
	var buried: Array[Eye] = board.eyes.values().filter(func(eye: Eye) -> bool: return _is_buried(board, eye.cell))
	var space := 3.0      # between two hearts. It shrinks until the next one fits
	var rounding := 0.001      # cells can be exactly this far apart
	while board.hearts().size() < count:
		var hearts := board.hearts()
		var beds := buried.filter(func(eye: Eye) -> bool:
			return hearts.all(func(heart: Eye) -> bool:
				return board.centre(heart.cell).distance_to(board.centre(eye.cell)) >= space - rounding))
		if beds.is_empty():
			space -= 0.5
			continue
		var heart: Eye = beds[dice.below(beds.size())]
		heart.hue = Magic.NONE
		heart.sewn = hearts.size() < caged
		heart.life = life


static func _is_buried(board: Board, cell: Vector2i) -> bool:
	return cell.y > 0 and cell.y < 4 and cell.x > 0 and cell.x < Board.width(cell.y) - 1 \
			and board.eyes_beside(cell).size() > 4
