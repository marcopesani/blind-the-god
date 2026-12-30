extends Mark


func _init() -> void:
	can_grow = false
	first_night = 5


const FINGERS := 5


func more_bursts(group: Cast.Burst) -> Array[Cast.Burst]:
	if group.cells.size() < FINGERS or group.hue == Magic.VOID:
		return []
	return [Cast.Burst.new(Magic.VOID, group.cells.slice(0, 1))]
