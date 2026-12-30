class_name BodyLayout
extends RefCounted
## Grows the body of a [Chamber]. The same chamber always gets the same one.

## The body changes its shape after this many rows, and hooks hold it at both walls there.
const SECTION := 9
const HEART_LIFE := 4
## Hearts of guardians, also of the ones that come back.
const GUARDIAN_LIFE := 1.4
const MOST_LIFE := 120
const DYED := 0.22


static func build(chamber: Chamber) -> Body:
	var rows := chamber.rows()
	var dice := Dice.new(chamber.origin * 7028)
	var body := Body.new(rows)
	_hang_eyes(body, chamber, rows, dice)
	_nail_to_walls(body, chamber, rows, dice)
	if chamber.dye != Magic.NONE:
		for cell in body.hue.size():
			if body.is_eye(cell) and dice.roll() < DYED:
				body.hue[cell] = chamber.dye
	body.clear(body.loose())
	_bury_hearts(body, chamber, rows, dice)
	return body


static func _hang_eyes(body: Body, chamber: Chamber, rows: int, dice: Dice) -> void:
	var sewn_share := minf(0.18, 0.06 + 0.02 * chamber.act) if chamber.has(&"sewn") else 0.0
	for row in rows:
		for column in Body.width(row):
			var cell := Body.cell_at(row, column)
			if not _is_in_shape(chamber.origin, Body.x_of(cell), row):
				continue
			if chamber.has(&"scar") and row % 11 == 7 and dice.roll() < 0.7:
				body.hue[cell] = Body.SCAR
				continue
			var kin := Array(body.around(cell)).filter(body.is_eye)
			var pick := floori(dice.roll() * kin.size() * 2.1)      # about half take the colour of a neighbour
			body.hue[cell] = body.hue[kin[pick]] if pick < kin.size() else dice.below(chamber.hues)
			if dice.roll() < sewn_share:
				body.sewn[cell] = 1


## Six shapes, one after the other from section to section.
static func _is_in_shape(night: int, x: float, row: int) -> bool:
	var side := absf(x / Board.COLS * 2 - 1)      # 0 at the middle, 1 at the walls
	var depth := row % SECTION / (SECTION - 1.0)
	@warning_ignore("integer_division")
	match (night + row / SECTION * 5) % 6:
		1: return depth <= 0.55 or side >= 0.25      # arch
		2: return depth <= 0.5 or floori(x / 1.5) % 2 == 0      # teeth
		4: return Vector2(side - 0.45, (depth - 0.6) * 0.9).length() >= 0.2      # sockets
		5: return row % 2 == 0 or side <= 0.3 or side >= 0.7 or depth <= 0.3      # ribs
	return true      # slab


static func _nail_to_walls(body: Body, chamber: Chamber, rows: int, dice: Dice) -> void:
	for row in range(SECTION, rows - 2, SECTION):
		for column: int in [0, Body.width(row) - 1]:
			var cell := Body.cell_at(row, column)
			if body.is_empty(cell):
				body.hue[cell] = dice.below(chamber.hues)
			body.hook[cell] = 1


## One heart for every nine rows, each in its own part of the body.
static func _bury_hearts(body: Body, chamber: Chamber, rows: int, dice: Dice) -> void:
	@warning_ignore("integer_division")
	var count := (1 + rows / 9) * (2 if chamber.special == &"hearts" else 1)
	var strength := GUARDIAN_LIFE if chamber.is_guardian or chamber.is_revenge else 1.0
	var life := mini(MOST_LIFE, roundi((HEART_LIFE + chamber.act) * strength))
	for i in count:
		var cell := _bed_near(body, floori((i + 0.5) * rows / count), rows, dice)
		if cell == Body.NOWHERE:
			continue
		body.hook[cell] = 0
		body.hue[cell] = Body.HEART
		body.life[cell] = life
		body.sewn[cell] = int(chamber.has(&"cage") and i % 2 == 0)


## A cell with eyes around it. If no such cell is near this row, the first eye below the roof.
static func _bed_near(body: Body, middle: int, rows: int, dice: Dice) -> int:
	var beds := PackedInt32Array()
	for row in range(maxi(1, middle - 2), mini(rows - 2, middle + 1) + 1):
		for column in range(1, Body.width(row) - 1):
			var cell := Body.cell_at(row, column)
			if not body.is_empty(cell) and body.within([cell], 1).size() > 4:
				beds.append(cell)
	if beds:
		return beds[dice.below(beds.size())]
	for cell in range(Body.COLS, body.hue.size()):
		if body.is_eye(cell):
			return cell
	return Body.NOWHERE
