class_name Dice
extends RefCounted
## Chance that can be repeated: the same seed always gives the same rolls (mulberry32).

const MASK := 0xFFFFFFFF

## A new [Dice] with this state rolls the same from here on.
var state: int


func _init(rng_seed: int) -> void:
	state = rng_seed & MASK


## From 0 up to, but never, 1.
func roll() -> float:
	state = (state + 0x6D2B79F5) & MASK
	var t := ((state ^ state >> 15) * (1 | state)) & MASK
	t = (t + (((t ^ t >> 7) * (61 | t)) & MASK) & MASK) ^ t
	return (t ^ t >> 14) / 4294967296.0


## A whole number from 0 up to, but never, [param count].
func below(count: int) -> int:
	return floori(roll() * count)


func shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := below(i + 1)
		var moved: Variant = list[i]
		list[i] = list[j]
		list[j] = moved
