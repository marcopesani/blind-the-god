class_name Lightning
extends Node2D
## A bolt that runs from the first point of the cue through all its targets.

const STRANDS := 3
const CORNERS := 5
const JITTER := 19.0
const LAYERS: Dictionary[float, Color] = {26.0: Color(0.55, 0.35, 1, 0.35), 9.0: Color(0.78, 0.71, 1, 0.8), 4.0: Color.WHITE}

@export var where: Effect.Where
@export var seconds := 0.55

var _way: PackedVector2Array
var _age := 0.0


func play(cue: Cue, _effects: Effects) -> void:
	_way = Transform2D(0, -position) * (cue.points.slice(0, 1) + cue.targets)
	if _way.size() < 2:
		queue_free()


func _process(delta: float) -> void:
	_age += delta
	if _age >= seconds:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _way.size() < 2:
		return
	for strand in STRANDS:
		var line := _crooked()
		for thickness in LAYERS:
			draw_polyline(line, LAYERS[thickness], thickness * (1 - _age / seconds))


func _crooked() -> PackedVector2Array:
	var line: PackedVector2Array = [_way[0]]
	for i in range(1, _way.size()):
		for corner in range(1, CORNERS):
			line.append(_way[i - 1].lerp(_way[i], corner / float(CORNERS)) \
					+ Vector2(randf_range(-JITTER, JITTER), randf_range(-JITTER, JITTER)))
		line.append(_way[i])
	return line
