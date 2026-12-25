class_name Tears
extends Node2D
## Blood that runs from the lower lid of the god, longer with every wound.

const COUNT := 6
const LONGEST := 450.0
const DARK := Color("46040a")
const BRIGHT := Color("a81318")
const SHINE := Color(1, 0.75, 0.67, 0.75)
## Half the width of the lid, and how deep it hangs in the middle.
const LID := 177.0
const LID_DEPTH := 90.0

var wounds := 0.0

var _shown := 0.0
var _time := 0.0


func _process(delta: float) -> void:
	if not wounds:
		return
	_time += delta
	_shown = lerpf(_shown, wounds, minf(1, delta * 2))
	queue_redraw()


func _draw() -> void:
	if not _shown:
		return
	for i in COUNT:
		var own := fposmod(sin(i * 127.1 + 1558.5) * 43758.5453, 1)
		var x := (i - 2.5) * 40 + (own - 0.5) * 27
		var from := Vector2(x, LID_DEPTH * (1 - (x / LID) ** 2))
		var length := minf(LONGEST, _shown * 60) * (0.35 + own) + sin(_time * 0.8 + i) * 7
		_draw_tear(from, from + Vector2((own - 0.5) * 28, maxf(1, length)), 5 + own * 6)


func _draw_tear(from: Vector2, to: Vector2, width: float) -> void:
	var middle := (from + to) / 2 + Vector2((to.x - from.x) / 4, 0)
	draw_polygon([from + Vector2(-width, 0), from + Vector2(width, 0), middle + Vector2(width * 0.6, 0), to + Vector2(width * 0.9, 0),
			to - Vector2(width * 0.9, 0), middle - Vector2(width * 0.6, 0)], [DARK, DARK, BRIGHT, BRIGHT, BRIGHT, BRIGHT])
	draw_circle(to, width * 0.9, BRIGHT)
	draw_circle(to - Vector2(width * 0.25, 0), width * 0.25, SHINE)
