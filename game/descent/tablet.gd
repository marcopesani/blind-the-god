class_name Tablet
extends Tile
## A tile as wide as the screen, that also says what the thing does.

## Set before it enters the tree. A few words beside the name.
var tag := ""


func _ready() -> void:
	super()
	%Tag.text = tag
	%Details.text = face.details
