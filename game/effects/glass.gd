class_name Glass
extends Control
## The glass of the screen: light that floods it, and blood that hits it and runs down.

const BLOOD := preload("res://game/art/fx_blood.webp")
const FLASH_ALPHA := 0.24
const SMEAR_SECONDS := 2.8
const SMEAR_COLOUR := Color(0.5, 0.36, 0.36, 0.72)
const MOST_SMEARS := 12
## The sheet has its full splashes at the end.
const FIRST_FRAME := 10

@onready var _light: ColorRect = $Light
@onready var _smears: Node2D = $Smears


func flash(colour: Color, seconds: float) -> void:
	_light.color = Color(colour, FLASH_ALPHA)
	create_tween().tween_property(_light, ^"color:a", 0.0, seconds)


func smear() -> void:
	if _smears.get_child_count() >= MOST_SMEARS:
		return
	var screen := _light.size
	var blood := Sprite2D.new()
	blood.texture = BLOOD
	blood.hframes = 4
	blood.vframes = 4
	blood.frame = randi_range(FIRST_FRAME, 15)
	blood.position = Vector2(randf() * screen.x, randf() * screen.y * 0.8)
	blood.rotation = randf() * TAU
	blood.modulate = SMEAR_COLOUR
	_smears.add_child(blood)
	var wide := randf_range(1.5, 5.0) * screen.x / 9.0 / (BLOOD.get_width() / 4.0)
	var tween := blood.create_tween().set_parallel()
	tween.tween_property(blood, ^"scale", Vector2.ONE * wide, 0.1).from(Vector2.ONE * wide / 2)
	tween.tween_property(blood, ^"position:y", blood.position.y + 210, SMEAR_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(blood, ^"modulate:a", 0.0, SMEAR_SECONDS)
	tween.chain().tween_callback(blood.queue_free)
