class_name Tablet
extends Button
## A picture with a name and what it does, as wide as the screen. The place of the tablet stays still, and the slab
## moves on it.

const COME_SECONDS := 0.4
const REST := Color(1, 1, 1, 0.62)

## Set before it enters the tree.
var face: TabletFace
## A few words beside the name.
var tag := ""


func _ready() -> void:
	%Picture.texture = face.picture
	%Title.text = face.title
	%Tag.text = tag
	%Details.text = face.details
	if toggle_mode:
		_toggled(button_pressed)


func _toggled(is_on: bool) -> void:
	%Glow.visible = is_on
	modulate = Color.WHITE if is_on else REST


## Slides in from the right.
func come(delay: float) -> void:
	$Slab.position.x = Stage.WIDTH * 1.5
	create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD).tween_property($Slab, ^"position:x", 0.0, COME_SECONDS).set_delay(delay)
