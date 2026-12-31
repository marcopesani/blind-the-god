class_name Sample
extends Resource
## A small body and one throw that show what a mark does. The rules play it twice, with the mark and without.

## What the mark makes more of.
enum Count { EYES, LINKS, WOUNDS, TURNED, CANDLES, BLOOD, RAGE, STAINED }

const COUNTED: Dictionary[Count, String] = {
	Count.EYES: "Eyes that die", Count.LINKS: "Links in the chain", Count.WOUNDS: "Hits on hearts", Count.TURNED: "Eyes that rot",
	Count.CANDLES: "Candles that burn", Count.BLOOD: "Blood that you win", Count.RAGE: "Rage, of 50",
	Count.STAINED: "Eyes that change colour",
}
## The eyes in [member rows], in the order of [Magic]. A capital is sewn. H is a heart, S a scar, and a dot is empty.
const LETTERS := "rybwgv"

@export var counts := Count.EYES
## What must be true for this mark, if the player cannot see it.
@export var note: String
@export var rows: PackedStringArray
@export_group("Throw")
@export var loaded := Magic.FIRE
@export var angle := PI / 2
## An aimed card that is used in place of the eye.
@export var card: StringName
## How many times the chain can go on without the mark.
@export var links := 0
@export_group("Night")
@export var heart_life := 6
## Cells that are nailed to the wall.
@export var nailed: PackedInt32Array
## Cells that the relic paints.
@export var dyed: PackedInt32Array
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
				".": pass
				"S": made.put(cell, Body.SCAR)
				"H":
					made.put(cell, Body.HEART)
					made.life[cell] = heart_life
				_:
					made.put(cell, LETTERS.find(letter.to_lower()))
					made.sewn[cell] = int(letter != letter.to_lower())
	for cell in nailed:
		made.hook[cell] = 1
	return made
