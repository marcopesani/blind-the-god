class_name Candles
extends Node2D
## The throws that are left before the god moves.

const PICTURES: Array[Texture2D] = [preload("res://game/art/candle0.webp"), preload("res://game/art/candle1.webp"), preload("res://game/art/candle2.webp")]
const SIZES: Array[Vector2] = [Vector2(42, 110), Vector2(50, 75.5), Vector2(52, 45.3)]
const FLAMES := preload("res://game/art/flames.webp")
const GLOW := preload("res://game/battle/glow.tres")

@export var embers: CPUParticles2D

var _lit := 0
var _count := 0
var _age := 0.0


## Where this candle burns, on the stage.
static func flame_of(candle: int) -> Vector2:
	return Vector2(30 + candle * 36, Stage.STONE - SIZES[_kind(candle)].y)


func light(lit: int, count: int) -> void:
	_lit = lit
	_count = count
	embers.emitting = lit > 0
	if lit:
		embers.emission_points = PackedVector2Array(range(lit).map(flame_of))


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	for candle in _count:
		var kind := _kind(candle)
		var top := flame_of(candle)
		var is_lit := candle < _lit
		draw_texture_rect(PICTURES[kind], Rect2(top - Vector2(SIZES[kind].x / 2, 0), SIZES[kind]), false,
				Color.WHITE if is_lit else Color(0.38, 0.36, 0.36))
		if not is_lit:
			continue
		var beat := sin(_age * 11 + candle * 2.1) * 0.6 + sin(_age * 23 + candle) * 0.4
		var tall := 56 + beat * 3
		draw_texture_rect(GLOW, Rect2(top - Vector2(100, 100 + tall * 0.3), Vector2(200, 200)), false, Color(1, 0.69, 0.25, 0.4 + beat * 0.03))
		draw_texture_rect_region(FLAMES, Rect2(top - Vector2(tall * 0.36, tall * 0.86), Vector2(tall * 0.72, tall)),
				Rect2(int(_age * 9 + candle * 1.7) % 4 * 100, 0, 100, 140))


static func _kind(candle: int) -> int:
	return (candle * 2 + 1) % 3
