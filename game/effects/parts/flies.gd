class_name Flies
extends Node2D
## A swarm that flies from here to every target of the cue.

const SECONDS := 0.7
const STAY := 0.4
const WING := Color(0.75, 0.78, 0.82, 0.4)
const BODY := Color("0a0807")
const EYE := Color("e2301e")

@export var where: Effect.Where
@export var for_each_target := 9

var _age := 0.0
## For each fly: where it goes in x and y, when it starts, and its own rhythm.
var _swarm: PackedVector4Array


func play(cue: Cue, _effects: Effects) -> void:
	for target in cue.targets:
		for i in for_each_target:
			_swarm.append(Vector4(target.x - position.x, target.y - position.y, randf() * 0.25, randf() * 99))


func _process(delta: float) -> void:
	_age += delta
	if _age > SECONDS + STAY:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for fly in _swarm:
		var time := _age - fly.z
		if time < 0:
			continue
		var done := minf(1, time / SECONDS) ** 1.4
		var wild := 60 * (1 - done) + 20
		var at := Vector2(fly.x, fly.y) * done + Vector2(sin(_age * 17 + fly.w), cos(_age * 21 + fly.w * 2)) * wild
		draw_line(at + Vector2(-10, -5 + sin(_age * 80 + fly.w) * 5), at + Vector2(10, -5 - sin(_age * 80 + fly.w) * 5), WING, 6)
		draw_circle(at, 5.5, BODY)
		draw_circle(at + Vector2(3, -2), 2, EYE)
