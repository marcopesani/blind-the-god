class_name Word
extends Node2D
## Words that jump out and float up.

const SECONDS := 1.3
const OUTLINE := Color("140405")
## Room that the words keep to the walls.
const MARGIN := 20.0
## Words stay below the score and the god's next move.
const TOP := 100.0
## Over the blood on the glass.
const LAYER := 15

@export var where: Effect.Where
@export var font: Font
## A %d becomes the strength of the cue. Empty: the text of the cue.
@export var text := ""
@export var colour := Color("f4ead0")
@export var cue_colour := false
@export var size_min := 60.0
## Larger letters for the strength of the cue.
@export var size_per_strength := 0.0
@export var size_max := 120.0

var _age := 0.0
var _size := 0
var _half := 0.0


func play(cue: Cue, _effects: Effects) -> void:
	if text.is_empty():
		text = cue.text
	elif "%d" in text:
		text %= roundi(cue.strength)
	if cue_colour:
		colour = cue.colour
	_size = roundi(minf(size_max, size_min + size_per_strength * cue.strength))
	_half = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x / 2
	if _half > Stage.WIDTH / 2 - MARGIN:
		_size = roundi(_size * (Stage.WIDTH / 2 - MARGIN) / _half)
		_half = Stage.WIDTH / 2 - MARGIN
	z_index = LAYER
	position.x = clampf(position.x, _half + MARGIN, Stage.WIDTH - _half - MARGIN)
	position.y = maxf(position.y, TOP)
	for other: Word in get_tree().get_nodes_in_group(&"words"):
		if other._covers(self):
			position.y = other.position.y + _size
	add_to_group(&"words")


func _covers(other: Word) -> bool:
	return absf(other.position.x - position.x) < _half + other._half and absf(other.position.y - position.y) < maxi(_size, other._size) * 0.8


func _process(delta: float) -> void:
	_age += delta
	var done := _age / SECONDS
	if done >= 1:
		queue_free()
	position.y = maxf(TOP, position.y - 100 * delta / SECONDS)
	scale = Vector2.ONE * (1 + 0.5 * maxf(0, 1 - done * 9))
	modulate.a = minf(1, (1 - done) * 2.5)


func _draw() -> void:
	draw_string_outline(font, Vector2(-_half, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, 16, OUTLINE)
	draw_string(font, Vector2(-_half, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, colour)
