class_name Body
extends RefCounted
## The body of eyes and hearts in the descent. It can be hundreds of rows long, so it is kept in plain numbers:
## a cell is one number, row * [constant Board.COLS] + column, on the same grid as [Board].

const COLS := Board.COLS
## What a cell holds besides the colours of [Magic].
const NONE := Magic.NONE
const SCAR := 6
const HEART := 7
## Empty rows at the end, for eyes that stick there.
const SPARE_ROWS := 16
const NOWHERE := -1
## The six ways out of a cell: left, right, up left, up right, down left, down right.
const WAYS := 6

var hue: PackedInt32Array
## 1 for an eye with stitches, or for a heart in a cage.
var sewn: PackedByteArray
## Hits that a heart can still take.
var life: PackedByteArray
## 1 where the body is nailed to the wall. These cells hold the others, like the roof and the hearts.
var hook: PackedByteArray
## Rows that the body has moved down. A long body starts far above the screen, so this is mostly below 0.
var drop := 0

## Steps to the six cells around a cell, for each column of an even row and then of an odd one.
static var _steps := _make_steps()


## The way of a thrown eye: its corners, and the cell where it stops.
class Flight:
	var points: PackedVector2Array = [Board.CANNON]
	var cell := NOWHERE


## What happened when the wound closed.
class Closing:
	## For each row of the body, its number from before.
	var rows := PackedInt32Array()
	## What fell out, in the cells from before.
	var fallen := PackedInt32Array()

	func has_moved() -> bool:
		return not rows.is_empty() and rows[-1] >= rows.size()


func _init(rows := 0) -> void:
	resize(rows)


static func from_data(data: Dictionary) -> Body:
	var body := Body.new()
	body.hue = data.hue
	body.sewn = data.sewn
	body.life = data.life
	body.hook = data.hook
	body.drop = data.drop
	return body


func to_data() -> Dictionary:
	return { hue = hue, sewn = sewn, life = life, hook = hook, drop = drop }


func copy() -> Body:
	var body := Body.new()
	body.hue = hue.duplicate()
	body.sewn = sewn.duplicate()
	body.life = life.duplicate()
	body.hook = hook.duplicate()
	body.drop = drop
	return body


## Makes room for this many rows, and the spare ones. New cells are empty.
func resize(rows: int) -> void:
	var before := hue.size()
	var cells := (rows + SPARE_ROWS) * COLS
	hue.resize(cells)
	for cell in range(before, cells):
		hue[cell] = NONE
	sewn.resize(cells)
	life.resize(cells)
	hook.resize(cells)


@warning_ignore("integer_division")
static func row_of(cell: int) -> int:
	return cell / COLS


static func column_of(cell: int) -> int:
	return cell % COLS


static func cell_at(row: int, column: int) -> int:
	return row * COLS + column


static func width(row: int) -> int:
	return COLS - row % 2


## The middle of the cell from left to right, in eyes.
static func x_of(cell: int) -> float:
	return cell % COLS + 0.5 + row_of(cell) % 2 / 2.0


func y_of(cell: int) -> float:
	return (row_of(cell) + drop) * Board.ROW_HEIGHT + 0.5


func centre(cell: int) -> Vector2:
	return Vector2(x_of(cell), y_of(cell))


func rows() -> int:
	return row_of(hue.size())


func around(cell: int) -> PackedInt32Array:
	var near := PackedInt32Array()
	for step in _steps[row_of(cell) % 2 * COLS + cell % COLS]:
		var at := cell + step
		if at >= 0 and at < hue.size():
			near.append(at)
	return near


## Everything alive within this many steps around the cells, the nearest first.
func within(cells: PackedInt32Array, steps: int) -> PackedInt32Array:
	var seen := PackedByteArray()
	seen.resize(hue.size())
	for cell in cells:
		seen[cell] = 1
	var found := PackedInt32Array()
	var edge := cells
	for i in steps:
		var next := PackedInt32Array()
		for cell in edge:
			for at in around(cell):
				if not seen[at] and hue[at] != NONE:
					seen[at] = 1
					next.append(at)
		found.append_array(next)
		edge = next
	return found


## The group of this colour that an eye in this cell would join, with the cell itself first.
func group(cell: int, colour: int, with_sewn: bool) -> PackedInt32Array:
	var seen: Dictionary[int, bool] = { cell: true }
	var found: PackedInt32Array = [cell]
	var next := 0
	while next < found.size():
		for at in around(found[next]):
			if hue[at] == colour and not seen.has(at) and (with_sewn or not sewn[at]):
				seen[at] = true
				found.append(at)
		next += 1
	return found


## The next cell in one of the six ways, or [constant NOWHERE] at the edge.
func step(cell: int, way: int) -> int:
	var odd := row_of(cell) % 2
	var to_row := row_of(cell) + [0, 0, -1, -1, 1, 1][way] as int
	var to_column := column_of(cell) + ([-1, 1][way] if way < 2 else way % 2 - 1 + odd) as int
	if to_row < 0 or to_row >= rows() or to_column < 0 or to_column >= width(to_row):
		return NOWHERE
	return cell_at(to_row, to_column)


## Everything alive this many rows straight below, or above if it is less than 0.
func straight(cell: int, down: int) -> PackedInt32Array:
	var x := x_of(cell)
	return PackedInt32Array(Array(row(row_of(cell) + down)).filter(func(at: int) -> bool: return absf(x_of(at) - x) < 0.6))


## The first cells on the shortest way through the flesh to a heart, not to those in [param skipped].
func way_to_heart(cells: PackedInt32Array, length: int, skipped: PackedInt32Array) -> PackedInt32Array:
	var from := PackedInt32Array()
	from.resize(hue.size())
	from.fill(NOWHERE)
	const START := -2
	for cell in cells:
		from[cell] = START
	var queue := cells.duplicate()
	var next := 0
	while next < queue.size():
		var cell := queue[next]
		next += 1
		if hue[cell] == HEART and cell not in skipped:
			var way := PackedInt32Array()
			while from[cell] != START:
				way.append(cell)
				cell = from[cell]
			way.reverse()
			return way.slice(0, length)
		for at in around(cell):
			if hue[at] != NONE and from[at] == NOWHERE:
				from[at] = cell
				queue.append(at)
	return []


## Everything alive in this row, if there is such a row.
func row(number: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	if number >= 0 and number < rows():
		for cell in range(cell_at(number, 0), cell_at(number, width(number))):
			if hue[cell] != NONE:
				found.append(cell)
	return found


func hearts() -> PackedInt32Array:
	var found := PackedInt32Array()
	var at := hue.find(HEART)
	while at >= 0:
		found.append(at)
		at = hue.find(HEART, at + 1)
	return found


## How many eyes, scars and hearts are left.
func count() -> int:
	return hue.size() - hue.count(NONE)


func is_empty(cell: int) -> bool:
	return hue[cell] == NONE


## A colour that a thrown eye can match and that magic can light.
func is_eye(cell: int) -> bool:
	return hue[cell] >= 0 and hue[cell] < SCAR


## The last row that holds something, or -1.
func lowest_row() -> int:
	for cell in range(hue.size() - 1, -1, -1):
		if hue[cell] != NONE:
			return row_of(cell)
	return -1


func is_past_wire() -> bool:
	return lowest_row() + drop >= Board.LIMIT


## Something new in an empty cell. A nail that is still in the wall there does not hold it.
func put(cell: int, colour: int) -> void:
	hue[cell] = colour
	hook[cell] = 0


func clear(cells: PackedInt32Array) -> void:
	for cell in cells:
		hue[cell] = NONE
		sewn[cell] = 0
		life[cell] = 0


## What nothing holds up any more after these cells were emptied, from top to bottom.
func loose_after(emptied: PackedInt32Array) -> PackedInt32Array:
	var starts := PackedInt32Array()
	for cell in emptied:
		starts.append_array(around(cell))
	return _loose(starts)


## What nothing holds up, from top to bottom.
func loose() -> PackedInt32Array:
	return _loose(PackedInt32Array(range(hue.size())))


## Looks from each start for something that holds. A search ends at the first hold, so only
## the parts that are really loose are walked to their end.
func _loose(starts: PackedInt32Array) -> PackedInt32Array:
	const HELD := 1
	const LOOSE := 2
	var fate := PackedByteArray()
	fate.resize(hue.size())
	var found := PackedInt32Array()
	for start in starts:
		if hue[start] == NONE or fate[start]:
			continue
		var part: PackedInt32Array = [start]
		fate[start] = LOOSE
		var is_held := _holds(start)
		var next := 0
		while next < part.size() and not is_held:
			for at in around(part[next]):
				if hue[at] == NONE or fate[at] == LOOSE:
					continue
				if fate[at] == HELD or _holds(at):
					is_held = true
					break
				fate[at] = LOOSE
				part.append(at)
			next += 1
		if is_held:
			for cell in part:
				fate[cell] = HELD
		else:
			found.append_array(part)
	found.sort()
	return found


func _holds(cell: int) -> bool:
	return cell < COLS or hue[cell] == HEART or hook[cell]


## Follows a thrown eye off the walls until it meets something or leaves through the top.
## The numbers are worked out one by one, because this runs over many cells while the player aims.
func flight(angle: float) -> Flight:
	var path := Flight.new()
	var dx := cos(angle)
	var dy := -sin(angle)
	var x := Board.CANNON.x as float
	var y := Board.CANNON.y as float
	var alive := PackedInt32Array()
	for cell in range(maxi(0, -drop - 1) * COLS, hue.size()):
		if hue[cell] != NONE:
			alive.append(cell)
	for bounce in 40:
		var wall := INF if dx == 0 else ((COLS - 0.5 if dx > 0 else 0.5) - x) / dx
		var reach := (maxi(drop, -2) * Board.ROW_HEIGHT + 0.5 - y) / dy
		var hit := NOWHERE
		for cell in alive:
			var away_x := x_of(cell) - x
			var away_y := y_of(cell) - y
			var along := away_x * dx + away_y * dy
			var off := absf(away_x * dy - away_y * dx)
			if along <= 0 or off >= Board.REACH:
				continue
			var touch := maxf(0, along - sqrt(Board.REACH * Board.REACH - off * off))
			if touch < reach:
				reach = touch
				hit = cell
		var length := minf(wall, reach)
		x += dx * length
		y += dy * length
		path.points.append(Vector2(x, y))
		if wall >= reach:
			var row_there := maxi(0, -drop - 2)
			if hit == NOWHERE and row_there > 0:      # no roof there: it stops beside the nearest thing
				hit = _nearest_alive(x, y)
			var beds := around(hit) if hit >= 0 else PackedInt32Array(range(cell_at(row_there, 0), cell_at(row_there, width(row_there))))
			path.cell = _nearest_empty(beds, x, y)
			if path.cell >= 0:
				path.points.append(centre(path.cell))
			return path
		dx = -dx
	return path


func _nearest_alive(x: float, y: float) -> int:
	var nearest := NOWHERE
	var least := INF
	for cell in hue.size():
		if hue[cell] == NONE:
			continue
		var gap := (x_of(cell) - x) ** 2 + (y_of(cell) - y) ** 2
		if gap < least:
			nearest = cell
			least = gap
	return nearest


func _nearest_empty(cells: PackedInt32Array, x: float, y: float) -> int:
	var nearest := NOWHERE
	var least := INF
	for cell in cells:
		var gap := (x_of(cell) - x) ** 2 + (y_of(cell) - y) ** 2
		if hue[cell] == NONE and gap < least:
			nearest = cell
			least = gap
	return nearest


## How far a thing flies from the claws in a straight line: to the first wall, or out of sight.
static func line_length(angle: float) -> float:
	const FAR := 15.5
	var dx := absf(cos(angle))
	return FAR if dx == 0 else minf(FAR, (COLS / 2.0 - 0.5) / dx)


## Everything alive on the straight line from the claws up to the first wall.
func on_line(angle: float, half_width: float) -> PackedInt32Array:
	var dx := cos(angle)
	var dy := -sin(angle)
	var length := line_length(angle)
	var found := PackedInt32Array()
	for cell in range(maxi(0, -drop - 8) * COLS, hue.size()):
		if hue[cell] == NONE:
			continue
		var away_x := x_of(cell) - Board.CANNON.x
		var away_y := y_of(cell) - Board.CANNON.y
		var along := away_x * dx + away_y * dy
		if along > 0 and along < length + 0.5 and absf(away_x * dy - away_y * dx) < half_width:
			found.append(cell)
	return found


## This many of the lowest eyes and scars, the lowest first.
func lowest(most: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for cell in range(hue.size() - 1, -1, -1):
		if found.size() == most:
			break
		if hue[cell] != NONE and hue[cell] != HEART:
			found.append(cell)
	return found


## The wound closes: rows with at most [param sparse] eyes and no heart fall out, with all that only they held up,
## and the rest moves together.
func close_wound(sparse: int) -> Closing:
	var before := copy()
	var closing := Closing.new()
	closing.rows = _rows_that_stay(sparse)
	hue.clear()
	sewn.clear()
	life.clear()
	hook.clear()
	for number in closing.rows:
		var from := cell_at(number, 0)
		hue.append_array(before.hue.slice(from, from + COLS))
		sewn.append_array(before.sewn.slice(from, from + COLS))
		life.append_array(before.life.slice(from, from + COLS))
		hook.append_array(before.hook.slice(from, from + COLS))
	resize(closing.rows.size())
	clear(loose())
	clear(lonely_hearts())
	for number in before.rows():
		var now := closing.rows.find(number)
		for cell in before.row(number):
			if now < 0 or is_empty(cell_at(now, column_of(cell))):
				closing.fallen.append(cell)
	return closing


## Between two rows that stay, only an even number of rows falls out. An odd row lies half an eye to the side,
## so after an odd number the eyes would have to move sideways, away from the ones that they touch.
func _rows_that_stay(sparse: int) -> PackedInt32Array:
	var staying := PackedInt32Array()
	var gap := PackedInt32Array()
	for number in lowest_row() + 1:
		var cells := row(number)
		if cells.size() <= sparse and not Array(cells).any(func(cell: int) -> bool: return hue[cell] == HEART):
			gap.append(number)
			continue
		if gap.size() % 2:
			staying.append(_fullest_even(gap))
		staying.append(number)
		gap.clear()
	return staying


## The row with the most eyes among the first, the third, the fifth and so on.
func _fullest_even(numbers: PackedInt32Array) -> int:
	var fullest := numbers[0]
	for i in range(2, numbers.size(), 2):
		if row(numbers[i]).size() > row(fullest).size():
			fullest = numbers[i]
	return fullest


## Hearts with nothing around them.
func lonely_hearts() -> PackedInt32Array:
	var lonely := PackedInt32Array()
	for heart in hearts():
		if Array(around(heart)).all(is_empty):
			lonely.append(heart)
	return lonely


static func _make_steps() -> Array[PackedInt32Array]:
	var table: Array[PackedInt32Array] = []
	for odd in 2:
		for column in COLS:
			var steps := PackedInt32Array()
			var left := column - 1 + odd
			for step: Vector2i in [Vector2i(column - 1, 0), Vector2i(column + 1, 0), Vector2i(left, -1), Vector2i(left + 1, -1),
					Vector2i(left, 1), Vector2i(left + 1, 1)]:
				if step.x >= 0 and step.x < width(odd if step.y == 0 else 1 - odd):
					steps.append(step.y * COLS + step.x - column)
			table.append(steps)
	return table
