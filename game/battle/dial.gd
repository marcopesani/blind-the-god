class_name Dial
extends Control
## A round picture in a ring of segments: how many are left of how many.

const PIECES := 64
const DARK := Color("#140405")
const EMPTY := Color("#4a4038")
## Parts of the radius: where the middle of the ring is, how wide it is, and how far the picture goes. The ring
## covers the painted edge of the picture.
const RING := 0.9
const RING_WIDTH := 0.13
const PICTURE := 0.92
## The most of a segment that the gap before the next one takes, and how wide the gap is, in radians.
const MOST_GAP := 0.3
const GAP := 0.14
const KICK_SECONDS := 0.35

@export var picture: AtlasTexture:
	set(value):
		picture = value
		queue_redraw()
@export var colour := Color("#e2382c")
## Burns in this colour while the last one is left.
@export var last_colour := Color("#e2382c")

var _left := 0
var _full := 0
var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	self_modulate = Color.WHITE.lerp(Color(1.7, 1.15, 1.05), 0.5 + 0.5 * sin(_age * 9)) if _left == 1 else Color.WHITE


func show_count(left: int, full: int) -> void:
	if _full and left != _left:
		pivot_offset = size / 2
		create_tween().tween_property(self, ^"scale", Vector2.ONE, KICK_SECONDS).from(Vector2.ONE * 1.3) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_left = left
	_full = maxi(left, full)
	queue_redraw()


func _draw() -> void:
	var centre := size / 2
	var radius := minf(centre.x, centre.y)
	draw_circle(centre, radius, DARK, true, -1, true)
	if picture:
		Medal.draw_round(self, picture, centre, radius * PICTURE)
	draw_arc(centre, radius * RING, 0, TAU, PIECES, DARK, radius * (RING_WIDTH + 0.07), true)
	var step := TAU / maxi(1, _full)
	var gap := minf(GAP, step * MOST_GAP) if _full > 1 else 0.0
	for i in _full:
		var from := -PI / 2 + i * step + gap / 2
		var shade := EMPTY if i >= _left else last_colour if _left == 1 else colour
		draw_arc(centre, radius * RING, from, from + step - gap, maxi(3, ceili(PIECES / float(_full))), shade, radius * RING_WIDTH, true)
