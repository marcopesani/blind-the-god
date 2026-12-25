class_name Thrown
extends Node2D
## What flies through the air: an eye, or an aimed card.

## Eyes per second.
const EYE_SPEED := 24.0
const MISSILE_SPEED := 36.0
## For a card that works without a flight.
const PAUSE := 0.75
const TRAIL := preload("res://game/effects/trail.tscn")

var _is_flying := false


func is_flying() -> bool:
	return _is_flying


## Returns when it lands.
func fly(shot: Shot, card: Card) -> void:
	_is_flying = true
	position = Stage.at(shot.points[0])
	var tween := create_tween()
	if shot.points.size() == 1:
		tween.tween_interval(PAUSE)
	else:
		_dress(shot, Content.card(card.name) if card else null)
	for i in range(1, shot.points.size()):
		var seconds := shot.points[i - 1].distance_to(shot.points[i]) / (MISSILE_SPEED if shot.cell == Board.NOWHERE else EYE_SPEED)
		tween.tween_property(self, ^"position", Stage.at(shot.points[i]), seconds)
	await tween.finished
	for part in get_children():
		part.queue_free()
	_is_flying = false


func _dress(shot: Shot, card: CardFace) -> void:
	if card and card.missile:
		var missile := Sprite2D.new()
		missile.texture = card.missile
		missile.scale = Vector2.ONE * Claws.MISSILE_LENGTH / card.missile.get_height()
		missile.rotation = Vector2.UP.angle_to(shot.points[1] - shot.points[0])
		add_child(missile)
		return
	var view := EyeView.new()
	view.face = card.eye if card and card.eye else Content.eye(shot.hue)
	view.is_afraid = true
	add_child(view)
	var trail: CPUParticles2D = TRAIL.instantiate()
	trail.color = view.face.glow
	view.add_child(trail)
	view.look(Stage.at(shot.points[1] - shot.points[0]))
