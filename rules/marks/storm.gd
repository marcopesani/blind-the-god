extends Mark


func _init() -> void:
	can_grow = false
	kind = Kind.EVOLUTION
	needs = { Magic.BOLT: 2, Magic.FROST: 1 }


const Bolt := preload("res://rules/magics/bolt.gd")
const JUMPS := 2


func reach(body: Body, burst: Cast.Burst, power: int, reached: PackedInt32Array) -> PackedInt32Array:
	if burst.hue != Magic.BOLT:
		return []
	var more := PackedInt32Array()
	var hearts := PackedInt32Array()
	var way := reached
	for jump in JUMPS:
		if way.is_empty() or body.hue[way[-1]] != Body.HEART:
			break
		hearts.append(way[-1])
		way = body.way_to_heart(hearts.slice(-1), Bolt.reach_of(burst.cells.size(), power), hearts)
		more.append_array(way)
	return more
