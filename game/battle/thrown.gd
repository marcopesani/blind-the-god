class_name Thrown
extends Node2D
## What flies through the air: an eye, or an aimed card.

## Eyes per second.
const EYE_SPEED := 24.0
const MISSILE_SPEED := 36.0
## For a card that works without a flight.
const PAUSE := 0.75
const TRAIL := preload("res://game/effects/trail.tscn")

## How many times faster it flies than in the battle.
@export var haste := 1.0

var _is_flying := false


func is_flying() -> bool:
	return _is_flying


## Returns when it lands. A card with a picture of its own flies faster than an eye.
func fly(points: PackedVector2Array, hue: int, card: Card) -> void:
	var face := Content.card(card.name) if card else null
	var speed := MISSILE_SPEED if face and face.missile else EYE_SPEED
	_is_flying = true
	position = Stage.at(points[0])
	var tween := create_tween()
	if points.size() == 1:
		tween.tween_interval(PAUSE)
	else:
		_dress(points[1] - points[0], hue, face)
	for i in range(1, points.size()):
		var seconds := points[i - 1].distance_to(points[i]) / speed / haste
		tween.tween_property(self, ^"position", Stage.at(points[i]), seconds)
	await tween.finished
	for part in get_children():
		part.queue_free()
	_is_flying = false


func _dress(way: Vector2, hue: int, card: CardFace) -> void:
	if card and card.missile:
		var missile := Sprite2D.new()
		missile.texture = card.missile
		missile.scale = Vector2.ONE * Claws.MISSILE_LENGTH / card.missile.get_height()
		missile.rotation = Vector2.UP.angle_to(way)
		add_child(missile)
		return
	var view := EyeView.new()
	view.face = card.eye if card and card.eye else Content.eye(hue)
	view.is_afraid = true
	add_child(view)
	var trail: CPUParticles2D = TRAIL.instantiate()
	trail.color = view.face.glow
	view.add_child(trail)
	view.look(Stage.at(way))
