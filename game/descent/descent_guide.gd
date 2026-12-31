class_name DescentGuide
extends Guide
## The guide of the descent. It shows the first magic only: how far the chain goes is seen when it burns.

var _cast: Cast
var _body: BodyView
## The body on the screen is the one that the throw will hit.
var _is_clear := true


## Shows nothing when there is no cast. [param eye] is what the claws hold. Without [param is_clear], the body still
## changes, so only the way is shown.
func show_plan(cast: Cast, body: BodyView, eye: EyeFace, is_clear: bool) -> void:
	if cast:
		queue_redraw()      # the dots walk, and the rows can still move
	if cast == _cast and is_clear == _is_clear:
		return
	_cast = cast
	_body = body
	_is_clear = is_clear
	if cast:
		_show_way(cast.points, eye if cast.cell != Body.NOWHERE else null, _forecast())
	else:
		_hide_way()
	body.frighten(_hits())


func _hits() -> PackedInt32Array:
	var hits := PackedInt32Array()
	if _cast and _is_clear:
		for wave in _cast.waves:
			hits.append_array(wave.killed + wave.hurt + wave.slain + wave.turned)
	return hits


func _draw_hits() -> void:
	if not _is_clear:
		return
	for wave in _cast.waves:
		var colour := Content.eye(wave.bursts[0].hue).glow if wave.bursts else BONE if _eye else HIT
		for cell in wave.killed + wave.turned:
			draw_arc(_body.place_of(cell), EyeView.RADIUS * 1.04, 0, TAU, 40, colour, 6, true)
		for cell in wave.hurt + wave.slain:
			draw_arc(_body.place_of(cell), EyeView.RADIUS * 1.4, 0, TAU, 40, HEART, 6, true)


func _forecast() -> Array[Array]:
	var lines: Array[Array] = []
	if not _is_clear:
		return lines
	if _cast.is_stuck():
		if _cast.cell != Body.NOWHERE:
			lines.append(["Next chain +1", BONE])
		return lines
	for wave in _cast.waves:
		for one in wave.bursts:
			lines.append([Content.eye(one.hue).title, Content.eye(one.hue).glow])
	lines.append(["%d die first" % _cast.killed, BONE])
	if _cast.slain:
		lines.append(["Heart dies", HEART])
	elif _cast.wounds:
		lines.append(["Heart hit", HEART])
	return lines
