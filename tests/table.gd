class_name Table
extends RefCounted
## Sets up nights for the tests of the rules.

const LETTERS := "rybwgv"


## A night with this board. Each string is a row, and each letter is an eye: red, yellow, blue,
## white, green or violet. A capital is sewn. H is a heart with three lives, C is one in a cage.
static func night(rows: Array[String], loaded := Magic.FIRE) -> Night:
	var made := Night.new(1, [] as Array[StringName], Dice.new(1))
	made.board = Board.new()
	for row in rows.size():
		for column in rows[row].length():
			var letter := rows[row][column]
			var cell := Vector2i(column, row)
			if letter == "H" or letter == "C":
				var heart := Eye.new(cell, Magic.NONE, letter == "C")
				heart.life = 3
				made.board.add(heart)
			elif letter != ".":
				var hue := LETTERS.find(letter.to_lower())
				made.board.add(Eye.new(cell, hue, letter != letter.to_lower()))
	made.hues = 6
	made.loaded = loaded
	return made


## The board as [method night] takes it, without empty rows at the end.
static func rows(of: Night) -> Array[String]:
	var drawn: Array[String] = []
	for row in Board.LIMIT:
		var line := ""
		for column in Board.width(row):
			var eye: Eye = of.board.eyes.get(Vector2i(column, row))
			if not eye:
				line += "."
			elif eye.is_heart():
				line += "C" if eye.sewn else "H"
			else:
				line += LETTERS[eye.hue].to_upper() if eye.sewn else LETTERS[eye.hue]
		drawn.append(line)
	while drawn and drawn[-1].count(".") == drawn[-1].length():
		drawn.pop_back()
	return drawn


## The plan of a throw that stops in this cell, or null when no angle reaches it.
static func aim_at(on: Night, column: int, row: int) -> Shot:
	for step in 300:
		var shot := on.plan(lerpf(Night.AIM_MARGIN, PI - Night.AIM_MARGIN, step / 299.0))
		if shot.cell == Vector2i(column, row):
			return shot
	return null


## A night of the descent with this body, drawn as in [method night]. S is a scar. No chain goes on longer
## than [param links] times, and one time more.
static func descent(rows: Array[String], loaded := Magic.FIRE, links := 9, marks := Marks.new()) -> DescentNight:
	var body := Body.new(rows.size())
	for row in rows.size():
		for column in rows[row].length():
			var letter := rows[row][column]
			var cell := Body.cell_at(row, column)
			if letter == "H" or letter == "C":
				body.put(cell, Body.HEART)
				body.life[cell] = 3
				body.sewn[cell] = int(letter == "C")
			elif letter == "S":
				body.put(cell, Body.SCAR)
			elif letter != ".":
				body.put(cell, LETTERS.find(letter.to_lower()))
				body.sewn[cell] = int(letter != letter.to_lower())
	var made := DescentNight.new(Chamber.of(1), marks, links, Dice.new(1), body)
	made.loaded = loaded
	return made


## The body as [method descent] takes it, without empty rows at the end.
static func body_rows(body: Body) -> Array[String]:
	var drawn: Array[String] = []
	for row in body.lowest_row() + 1:
		var line := ""
		for column in Body.width(row):
			var cell := Body.cell_at(row, column)
			match body.hue[cell]:
				Body.NONE: line += "."
				Body.SCAR: line += "S"
				Body.HEART: line += "C" if body.sewn[cell] else "H"
				_: line += LETTERS[body.hue[cell]].to_upper() if body.sewn[cell] else LETTERS[body.hue[cell]]
		drawn.append(line)
	return drawn


## The plan of a throw in the descent that stops in this cell, or null when no angle reaches it.
static func cast_at(on: DescentNight, column: int, row: int) -> Cast:
	for step in 300:
		var cast := on.plan(lerpf(Vigil.AIM_MARGIN, PI - Vigil.AIM_MARGIN, step / 299.0))
		if cast.cell == Body.cell_at(row, column):
			return cast
	return null


static func marks(names_of_marks: Array[StringName]) -> Marks:
	var made := Marks.new()
	for mark in names_of_marks:
		made.add(mark)
	return made


## Puts this card in the hand.
static func give(to: Vigil, card_name: StringName) -> Card:
	var card := Card.named(card_name)
	to.deck.hand.append(card)
	return card


static func names(cards: Array[Card]) -> Array[StringName]:
	var found: Array[StringName] = []
	for card in cards:
		found.append(card.name)
	return found
