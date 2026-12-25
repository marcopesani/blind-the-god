class_name Board
extends RefCounted
## The hanging mass of eyes and hearts, and how a throw moves through it.
## One unit is the width of one eye. Odd rows are shifted half an eye to the right and hold one less.

const COLS := 9
## An eye that reaches this row is past the wire.
const LIMIT := 12
const ROW_HEIGHT := sqrt(3.0) / 2.0
const CANNON := Vector2(COLS / 2.0, LIMIT * ROW_HEIGHT + 1.15)
## A thrown eye may squeeze past others a little.
const REACH := 0.86
const NOWHERE := Vector2i(-1, -1)

var eyes: Dictionary[Vector2i, Eye] = {}
## Rows that the god has leaned down.
var drop := 0


## The way of a thrown eye: its corners, and the cell where it stops.
class Flight:
	var points: PackedVector2Array = [CANNON]
	var cell := NOWHERE


static func from_data(data: Dictionary) -> Board:
	var board := Board.new()
	board.drop = data.drop
	for eye: Dictionary in data.eyes:
		board.add(Eye.from_data(eye))
	return board


func to_data() -> Dictionary:
	return { drop = drop, eyes = eyes.values().map(func(eye: Eye) -> Dictionary: return eye.to_data()) }


static func width(row: int) -> int:
	return COLS - row % 2


static func neighbours(cell: Vector2i) -> Array[Vector2i]:
	var left := cell.x - 1 + cell.y % 2
	var near: Array[Vector2i] = []
	for at: Vector2i in [
		Vector2i(cell.x - 1, cell.y), Vector2i(cell.x + 1, cell.y),
		Vector2i(left, cell.y - 1), Vector2i(left + 1, cell.y - 1),
		Vector2i(left, cell.y + 1), Vector2i(left + 1, cell.y + 1),
	]:
		if at.y >= 0 and at.x >= 0 and at.x < width(at.y):
			near.append(at)
	return near


func centre(cell: Vector2i) -> Vector2:
	return Vector2(cell.x + 0.5 + cell.y % 2 / 2.0, (cell.y + drop) * ROW_HEIGHT + 0.5)


func add(eye: Eye) -> void:
	eyes[eye.cell] = eye


func remove(gone: Array[Eye]) -> void:
	for eye in gone:
		eyes.erase(eye.cell)


func hearts() -> Array[Eye]:
	return eyes.values().filter(func(eye: Eye) -> bool: return eye.is_heart())


func open_eyes() -> Array[Eye]:
	return eyes.values().filter(func(eye: Eye) -> bool: return eye.is_open())


func is_past_wire() -> bool:
	return eyes.keys().any(func(cell: Vector2i) -> bool: return cell.y + drop >= LIMIT)


func eyes_beside(cell: Vector2i) -> Array[Eye]:
	var beside: Array[Eye] = []
	for at in neighbours(cell):
		if eyes.has(at):
			beside.append(eyes[at])
	return beside


## Every cell that can be reached from the seeds through eyes that pass the test. Seeds come first.
func flood(seeds: Array[Vector2i], accept: Callable) -> Array[Vector2i]:
	var found: Array[Vector2i] = seeds.duplicate()
	var seen: Dictionary[Vector2i, bool] = {}
	for cell in seeds:
		seen[cell] = true
	var next := 0
	while next < found.size():
		for eye in eyes_beside(found[next]):
			if not seen.has(eye.cell) and accept.call(eye):
				seen[eye.cell] = true
				found.append(eye.cell)
		next += 1
	return found


## Eyes that nothing holds up. The roof and the hearts hold everything.
func loose_eyes() -> Array[Eye]:
	var holders: Array[Vector2i] = []
	for eye: Eye in eyes.values():
		if eye.cell.y == 0 or eye.is_heart():
			holders.append(eye.cell)
	var held: Dictionary[Vector2i, bool] = {}
	for cell in flood(holders, func(_eye: Eye) -> bool: return true):
		held[cell] = true
	return eyes.values().filter(func(eye: Eye) -> bool: return not held.has(eye.cell))


## All eyes within this many steps around the cells.
func around(cells: Array[Vector2i], steps: int) -> Array[Eye]:
	var seen: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		seen[cell] = true
	var found: Array[Eye] = []
	var edge := cells
	for i in steps:
		var next_edge: Array[Vector2i] = []
		for cell in edge:
			for eye in eyes_beside(cell):
				if not seen.has(eye.cell):
					seen[eye.cell] = true
					found.append(eye)
					next_edge.append(eye.cell)
		edge = next_edge
	return found


## Eyes that hang under the cells, down to this many rows.
func below(cells: Array[Vector2i], depth: int) -> Array[Eye]:
	return eyes.values().filter(func(eye: Eye) -> bool:
		return cells.any(func(cell: Vector2i) -> bool:
			return eye.cell.y > cell.y and eye.cell.y <= cell.y + depth \
					and absf(centre(eye.cell).x - centre(cell).x) < 0.6))


## The first eyes on the shortest way through the flesh to a heart.
func way_to_heart(cells: Array[Vector2i], length: int) -> Array[Eye]:
	var from: Dictionary[Vector2i, Vector2i] = {}
	for cell in cells:
		from[cell] = NOWHERE
	var queue: Array[Vector2i] = cells.duplicate()
	var next := 0
	while next < queue.size():
		var cell := queue[next]
		next += 1
		if eyes.has(cell) and eyes[cell].is_heart():
			var way: Array[Eye] = []
			while from[cell] != NOWHERE:
				way.push_front(eyes[cell])
				cell = from[cell]
			return way.slice(0, length)
		for eye in eyes_beside(cell):
			if not from.has(eye.cell):
				from[eye.cell] = cell
				queue.append(eye.cell)
	return []


func distance_to_wall(from: Vector2, dir: Vector2) -> float:
	return ((COLS - 0.5 if dir.x > 0 else 0.5) - from.x) / dir.x


func distance_to_roof(from: Vector2, dir: Vector2) -> float:
	return (drop * ROW_HEIGHT + 0.5 - from.y) / dir.y


## Follows a thrown eye off the walls until it meets another eye or the roof.
func flight(dir: Vector2) -> Flight:
	var path := Flight.new()
	while true:
		var from := path.points[-1]
		var wall := distance_to_wall(from, dir)
		var reach := distance_to_roof(from, dir)
		var hit: Eye = null
		for eye: Eye in eyes.values():
			var offset := centre(eye.cell) - from
			var along := offset.dot(dir)
			var off := absf(offset.cross(dir))
			if along <= 0 or off >= REACH:
				continue
			var touch := maxf(0, along - sqrt(REACH ** 2 - off ** 2))
			if touch < reach:
				hit = eye
				reach = touch
		path.points.append(from + dir * minf(wall, reach))
		if wall >= reach:
			path.cell = _nearest_free(neighbours(hit.cell) if hit else _roof_cells(), path.points[-1])
			path.points.append(centre(path.cell))
			break
		dir.x = -dir.x
	return path


func _roof_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for column in COLS:
		cells.append(Vector2i(column, 0))
	return cells


func _nearest_free(cells: Array[Vector2i], point: Vector2) -> Vector2i:
	var nearest := NOWHERE
	var least := INF
	for cell in cells:
		var gap := centre(cell).distance_to(point)
		if not eyes.has(cell) and gap < least:
			nearest = cell
			least = gap
	return nearest
