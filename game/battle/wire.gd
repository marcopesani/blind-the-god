class_name Wire
extends Node2D
## The wire that the eyes must not pass. The rites of the night hang on it.

const PICTURE := preload("res://game/art/wire.webp")
const HEIGHT := 52.0
## Where the rites hang, from left to right, in the order that they come.
const SLOTS: Array[float] = [0.62, 8.38, 1.52, 7.48, 2.42, 6.58, 3.25, 5.75, 4.05, 4.95]

var is_in_danger := false

var _medals: Dictionary[StringName, Medal] = {}
var _age := 0.0


func _ready() -> void:
	position.y = Stage.WIRE


func _process(delta: float) -> void:
	_age += delta
	self_modulate = Color.WHITE.lerp(Color(2.2, 0.35, 0.25), 0.65 + 0.35 * sin(_age * 6.6)) if is_in_danger else Color.WHITE
	for medal: Medal in _medals.values():
		medal.rotation = sin(_age * 1.6 + medal.position.x) * 0.06


func _draw() -> void:
	draw_texture_rect(PICTURE, Rect2(0, -HEIGHT / 2, Stage.WIDTH, HEIGHT), false)


func show_rites(powers: Dictionary[StringName, int]) -> void:
	for rite in powers:
		if not _medals.has(rite):
			_hang(rite)
		var count: Label = _medals[rite].get_child(0)
		count.text = "×%d" % powers[rite] if powers[rite] > 1 else ""


func place_of(rite: StringName) -> Vector2:
	return position + _medals[rite].position


## The rite under this point of the stage, or an empty name.
func rite_at(point: Vector2) -> StringName:
	for rite in _medals:
		if place_of(rite).distance_to(point) < 55:
			return rite
	return &""


## The rite has just helped.
func flare(rite: StringName) -> void:
	var tween := _medals[rite].create_tween()
	tween.tween_property(_medals[rite], ^"scale", Vector2.ONE * 1.75, 0.1)
	tween.parallel().tween_property(_medals[rite], ^"self_modulate", Color(1.8, 1.6, 1.3), 0.1)
	tween.tween_property(_medals[rite], ^"scale", Vector2.ONE, 1)
	tween.parallel().tween_property(_medals[rite], ^"self_modulate", Color.WHITE, 1)


func _hang(rite: StringName) -> void:
	var medal := Medal.new()
	medal.picture = Content.card(rite).picture
	medal.position = Vector2(SLOTS[_medals.size()] * Stage.EYE, 12)
	var count := Label.new()
	count.theme_type_variation = &"StageLabel"
	count.position = Vector2(14, 8)
	medal.add_child(count)
	_medals[rite] = medal
	add_child(medal)
	var tween := medal.create_tween()
	tween.tween_property(medal, ^"position:y", medal.position.y, 0.35).from(-700.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
