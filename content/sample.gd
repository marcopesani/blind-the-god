class_name Sample
extends Resource
## A few eyes and one throw that show what a mark does, and nothing else. The rules play it twice, with the mark and
## without, and a [Vision] shows both. How to write one is in docs/previews.md.

## What the mark makes more of.
enum Count { EYES, LINKS, WOUNDS, TURNED, CANDLES, BLOOD, RAGE, STAINED, CHARGE }

const COUNTED: Dictionary[Count, String] = {
	Count.EYES: "Eyes that die", Count.LINKS: "Links in the chain", Count.WOUNDS: "Hits on hearts", Count.TURNED: "Eyes that rot",
	Count.CANDLES: "Candles that burn", Count.BLOOD: "Blood that you win", Count.RAGE: "Rage, of 50",
	Count.STAINED: "Eyes that change colour",
	Count.CHARGE: "Links kept for the next chain",
}
## The eyes in [member rows], in the order of [Magic]. A capital is sewn.
const LETTERS := "rybwgv"
const EMPTY := "."
const HEART := "H"
const SCAR := "S"
## Where the thrown eye lands.
const TARGET := "*"
## An eye that a relic paints. It is white without the relic.
const PAINTED := "d"

@export var counts := Count.EYES
## What must be true for this mark, if the player cannot see it.
@export var note: String
## From the roof down, one letter for each place. An odd row lies half an eye to the right, and has 8 places, not 9.
@export var rows: PackedStringArray
## The mark looks at how many eyes fall with this throw.
@export var tells_falls := false
@export_group("Throw")
@export var loaded := Magic.FIRE
## It must bounce off a wall on its way.
@export var off_wall := false
## An aimed card that is used in place of the eye.
@export var card: StringName
## How many times the chain can go on without the mark.
@export var links := 0
@export_group("Night")
@export var heart_life := 6
## The first and the last eye of these rows are nailed to the wall.
@export var nailed_rows: PackedInt32Array
@export var dead_hearts := 0
## 0 for all of them.
@export var candles := 0
@export var blood := Vigil.BLOOD_START
@export var rage := 0
@export var eaten := 0
## Eyes that fell with the throw before.
@export var last_falls := 0
## Throws before this one that did not burst.
@export var stuck_throws := 0


func body() -> Body:
	var made := Body.new(rows.size())
	for row in rows.size():
		for column in rows[row].length():
			var letter := rows[row][column]
			var cell := Body.cell_at(row, column)
			match letter:
				EMPTY, TARGET: pass
				SCAR: made.put(cell, Body.SCAR)
				PAINTED: made.put(cell, Magic.BOLT)
				HEART:
					made.put(cell, Body.HEART)
					made.life[cell] = heart_life
				_:
					made.put(cell, LETTERS.find(letter.to_lower()))
					made.sewn[cell] = int(letter != letter.to_lower())
	for row in nailed_rows:
		for column: int in [0, Body.width(row) - 1]:
			var cell := Body.cell_at(row, column)
			made.hook[cell] = int(not made.is_empty(cell))
	return made


## All cells with this letter.
func cells_of(letter: String) -> PackedInt32Array:
	var found := PackedInt32Array()
	for row in rows.size():
		for column in rows[row].length():
			if rows[row][column] == letter:
				found.append(Body.cell_at(row, column))
	return found
