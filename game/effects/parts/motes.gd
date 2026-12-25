class_name Motes
extends Node2D
## Lights that fly from here to the first target of the cue, for example blood on its way to the flask.

@export var where: Effect.Where
@export var texture: Texture2D
@export var width := 120.0
@export var count := 1
## More motes for the strength of the cue.
@export var count_per_strength := 0.0
@export var most := 12
@export var seconds := 0.65
## Seconds between the first mote and the last.
@export var spread := 0.15
## How far to the side they swing.
@export var swing := 60.0
@export var cue_colour := false

var _age := 0.0
var _way: Vector2
var _starts: PackedFloat32Array


func play(cue: Cue, _effects: Effects) -> void:
	if cue.targets.is_empty():
		queue_free()
		return
	_way = cue.targets[0] - position
	if cue_colour:
		modulate = cue.colour
	for i in mini(most, count + roundi(count_per_strength * cue.strength)):
		_starts.append(randf() * spread)


func _process(delta: float) -> void:
	_age += delta
	if _age >= seconds + spread:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var side := -signf(_way.x) if _way.x else 1.0
	for start in _starts:
		var done := (_age - start) / seconds
		if done > 0 and done < 1:
			var at := _way * done * done + Vector2(sin(done * PI) * swing * side, 0)
			draw_texture_rect(texture, Rect2(at - Vector2.ONE * width / 2, Vector2.ONE * width), false)
