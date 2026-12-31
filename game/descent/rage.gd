class_name Rage
extends Button
## How close the player is to a rage: a ring that fills with every eye that dies, and burns when it is full.

const FACE := preload("res://content/tablets/frenzy.tres")
const DIM := Color(0.5, 0.5, 0.5)
const GLOW := Color(1.7, 1.15, 1.05)

var _night: DescentNight
var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	if _night:
		self_modulate = Color.WHITE.lerp(GLOW, 0.5 + 0.5 * sin(_age * 9)) if _night.is_raging() else DIM if _night.is_rage_spent else Color.WHITE


func show_night(night: DescentNight) -> void:
	_night = night
	queue_redraw()


func explain() -> String:
	if _night.is_raging():
		return "Rage! This chain is longer and lights more easily."
	var missing := ceili(DescentNight.RAGE - _night.rage)
	if missing <= 0:
		return "You had a rage already. The next one waits until the god has moved."
	return "Rage: after %d more dead eyes, one chain is longer and lights more easily." % missing


func _draw() -> void:
	if not _night:
		return
	var centre := size / 2
	var radius := minf(centre.x, centre.y)
	var share := 1.0 if _night.is_raging() else clampf(_night.rage / DescentNight.RAGE, 0, 1)
	draw_circle(centre, radius, Dial.DARK, true, -1, true)
	Medal.draw_round(self, FACE.picture, centre, radius * Dial.PICTURE)
	draw_arc(centre, radius * Dial.RING, 0, TAU, Dial.PIECES, Dial.EMPTY, radius * Dial.RING_WIDTH, true)
	if share:
		draw_arc(centre, radius * Dial.RING, -PI / 2, -PI / 2 + TAU * share, Dial.PIECES, Guide.HEART, radius * Dial.RING_WIDTH, true)
