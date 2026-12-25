class_name CardView
extends Control
## A card with its picture, name, words and cost. Drawn at the size of its frame, and scaled by its parent.

const SIZE := Vector2(320, 520)

## Set before it enters the tree.
var card: Card
## There is enough blood for it.
var is_ready := false
## It is in the claws.
var is_chosen := false

var _tween: Tween

@onready var _picture: TextureRect = $Picture
@onready var _title: Label = $Title
@onready var _cost: Label = $Drop/Cost
@onready var _glow: Panel = $Glow


func _ready() -> void:
	var face := Content.card(card.name)
	var picture: AtlasTexture = face.picture
	_picture.texture = picture
	var sheet := picture.atlas.get_size()
	_picture.set_instance_shader_parameter(&"region", Vector4(picture.region.position.x / sheet.x, picture.region.position.y / sheet.y,
			picture.region.size.x / sheet.x, picture.region.size.y / sheet.y))
	_picture.set_instance_shader_parameter(&"is_round", card.kind == Card.RITE)
	_title.text = face.title
	$Words.text = face.words
	show_state(card.cost, card.cost, false)


## [param blood] fills the picture from below until there is enough for the price.
func show_state(price: int, blood: int, chosen: bool) -> void:
	var was_ready := is_ready
	is_ready = blood >= price
	is_chosen = chosen
	_cost.text = str(price)
	_title.modulate = Color.WHITE if is_ready else Color(1, 1, 1, 0.65)
	_picture.set_instance_shader_parameter(&"fill", 1.0 if is_ready else blood / float(price))
	_glow.visible = is_ready
	_glow.modulate = Color(1.3, 1.2, 1) if is_chosen else Color(1, 1, 1, 0.55)
	if is_ready and not was_ready:
		var tween := create_tween()
		tween.tween_property(_picture, ^"self_modulate", Color(1.8, 1.6, 1.4), 0.15)
		tween.tween_property(_picture, ^"self_modulate", Color.WHITE, 0.5)


func go_to(place: Vector2, tilt: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, ^"position", place, seconds)
	_tween.tween_property(self, ^"rotation", tilt, seconds)


## Jumps up from where it rests, to be noticed.
func leap() -> void:
	var rest := position
	go_to(rest - Vector2(0, SIZE.y * scale.y * 0.15), rotation, 0.22)
	_tween.chain().tween_property(self, ^"position", rest, 0.35).set_trans(Tween.TRANS_BOUNCE)


## Rises, fades and frees itself.
func leave() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	go_to(position - Vector2(0, SIZE.y * scale.y * 0.45), rotation, 0.25)
	_tween.tween_property(self, ^"modulate:a", 0.0, 0.25)
	_tween.chain().tween_callback(queue_free)
