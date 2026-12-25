extends Node2D
## The stone at the foot of the stage.

const PICTURE := preload("res://game/art/altar.webp")
const WIDTH := Stage.WIDTH * 1.15
## Mirrored copies on each side, for wide screens.
const COPIES := 2


func _draw() -> void:
	var height := WIDTH * PICTURE.get_height() / PICTURE.get_width()
	draw_rect(Rect2(-WIDTH * COPIES, Stage.ALTAR + 8, WIDTH * COPIES * 3, 3000), Color("#060705"))
	for i in range(-COPIES, COPIES + 1):
		draw_set_transform(Vector2(Stage.WIDTH / 2 + i * WIDTH, Stage.ALTAR), 0, Vector2(-1 if i % 2 else 1, 1))
		draw_texture_rect(PICTURE, Rect2(-WIDTH / 2 - 1, 0, WIDTH + 2, height), false)
