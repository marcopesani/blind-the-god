extends GutTest

var _god: GodView


func before_each() -> void:
	var mass: Node2D = add_child_autofree(Node2D.new())
	_god = load("res://game/battle/god.tscn").instantiate()
	mass.add_child(_god)


# Given the god looks at the claws,
# when the player aims to the left and then to the right,
# then its iris follows.
func test_eye_follows_the_aim() -> void:
	var iris: Node2D = _god.get_node("Iris")
	_god.look_at_point = Vector2(0, 900)
	await wait_seconds(0.4)
	var left := iris.position.x
	_god.look_at_point = Vector2(900, 900)
	await wait_seconds(0.4)
	assert_lt(left, -5.0)
	assert_gt(iris.position.x, 5.0)


# Given an open eye,
# when the night is cleared,
# then the eye closes and stays closed.
func test_eye_closes_when_the_god_is_blind() -> void:
	var face: Sprite2D = _god.get_node("Face")
	await wait_process_frames(2)
	assert_eq(face.texture, GodView.FACE_OPEN)
	_god.play(Cue.new(&"cleared"))
	await wait_until(func() -> bool: return face.texture == GodView.FACE_SHUT, 3)
	await wait_seconds(0.2)
	assert_eq(face.texture, GodView.FACE_SHUT)
