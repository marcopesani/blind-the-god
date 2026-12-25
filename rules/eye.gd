class_name Eye
extends RefCounted
## One thing that hangs from the roof: an eye, or a heart.

## Column in x, row in y.
var cell: Vector2i
## A colour from [Magic]. Hearts have none.
var hue: int
## Stitches keep an eye out of every match. On a heart it is a cage that takes the first hit.
var sewn: bool
## Hits that a heart can still take. Always 0 for an eye.
var life := 0


func _init(at: Vector2i, colour: int, is_sewn := false) -> void:
	cell = at
	hue = colour
	sewn = is_sewn


func is_heart() -> bool:
	return life > 0


## Can be matched by a thrown eye.
func is_open() -> bool:
	return not sewn and not is_heart()
