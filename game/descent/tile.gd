class_name Tile
extends Button
## Something to choose: a picture with a name. The place of the tile stays still, and the slab moves on it.

const COME_SECONDS := 0.4
const REST := Color(1, 1, 1, 0.62)

## Set before it enters the tree.
var face: TabletFace


func _ready() -> void:
	%Picture.texture = face.picture
	%Title.text = face.title
	if toggle_mode:
		_toggled(button_pressed)


func _toggled(is_on: bool) -> void:
	%Glow.visible = is_on
	modulate = Color.WHITE if is_on else REST


## Slides in from the right.
func come(delay: float) -> void:
	$Slab.position.x = Stage.WIDTH * 1.5
	create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD).tween_property($Slab, ^"position:x", 0.0, COME_SECONDS).set_delay(delay)
