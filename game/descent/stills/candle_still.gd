extends Still
## The candles of a night. The mark adds one, with a ring.

const RING := 36.0

var _has_mark := false

@onready var _candles: Candles = $Candles


func frame() -> Rect2:
	return Rect2(-20, Stage.STONE - 185, Candles.flame_of(Vigil.CANDLES).x + 70, 200)


func show_with(has_mark: bool) -> void:
	_has_mark = has_mark
	var count := Vigil.CANDLES + int(has_mark)
	_candles.light(count, count)
	queue_redraw()


func _draw() -> void:
	if _has_mark:
		draw_arc(Candles.flame_of(Vigil.CANDLES), RING, 0, TAU, 40, TrialGuide.GOLD, 2.5, true)
