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


## Puts this card in the hand.
static func give(to: Night, card_name: StringName) -> Card:
	var card := Card.named(card_name)
	to.deck.hand.append(card)
	return card


static func names(cards: Array[Card]) -> Array[StringName]:
	var found: Array[StringName] = []
	for card in cards:
		found.append(card.name)
	return found
