class_name EyeView
extends Node2D
## One eye or heart.

const RADIUS := 47.0

var eye: Eye


func _draw() -> void:
	if eye.is_heart():
		draw_circle(Vector2.ZERO, RADIUS, Color("#7d0d11"))
		return
	var face := Content.eye(eye.hue)
	draw_circle(Vector2.ZERO, RADIUS, face.white)
	draw_circle(Vector2.ZERO, RADIUS * 0.5, face.colour)
	if eye.sewn:
		draw_circle(Vector2.ZERO, RADIUS, Color(0.2, 0.08, 0.07, 0.8))
