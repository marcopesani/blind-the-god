extends GutTest

const HERE := Vector2(450, 500)

var _effects: Effects
var _was_calm := Effects.calm


func before_each() -> void:
	Effects.calm = false
	_effects = add_child_autofree(load("res://game/effects/effects.tscn").instantiate())


func after_each() -> void:
	Effects.calm = _was_calm
	Engine.time_scale = 1


# Given every effect at once, from cues with and without places,
# when their time is over,
# then nothing of them is left in front of the game.
func test_every_effect_ends() -> void:
	for file in ResourceLoader.list_directory("res://game/effects/"):
		var effect := file.get_basename()
		if file.get_extension() == "tscn" and effect not in ["effects", "trail"]:
			_effects.play(Cue.new(effect, [HERE, HERE * 1.1], 3, Color.RED, [HERE * 0.5]))
			_effects.play(Cue.new(effect))
	var front := _effects.get_node("Front")
	assert_gt(front.get_child_count(), 0)
	await wait_until(func() -> bool: return front.get_child_count() == 0, 6)
	assert_eq(front.get_children().map(func(left: Node) -> String: return left.name), [])
	assert_eq(Engine.time_scale, 1.0)


# Given a cue that has no effect,
# when it is played,
# then nothing appears.
func test_unknown_cue_shows_nothing() -> void:
	_effects.play(Cue.new(&"nothing_has_this_name", [HERE]))
	assert_eq(_effects.get_node("Front").get_child_count(), 0)


# Given two magics that burst in the same place,
# when their names jump out,
# then one stands below the other and both can be read.
func test_words_do_not_cover_each_other() -> void:
	var heights: Array[float] = []
	for magic: StringName in [&"fire", &"frost"]:
		var cue := Cue.new(magic, [HERE])
		cue.text = "Wildfire"
		_effects.play(cue)
	for word: Word in get_tree().get_nodes_in_group(&"words"):
		heights.append(word.position.y)
	assert_eq(heights.size(), 2)
	assert_gt(absf(heights[0] - heights[1]), 60.0)


# Given a long battle,
# when more eyes burst than the altar can hold,
# then the oldest flesh goes away.
func test_remains_do_not_pile_up() -> void:
	for i in Effects.MOST_REMAINS + 5:
		_effects.keep_on_altar(Node2D.new())
	await wait_process_frames(2)
	assert_eq(_effects.get_node("Altar").get_child_count(), Effects.MOST_REMAINS)


# Given a shake,
# when the battle closes in the middle of it,
# then the next screen stands still in its place.
func test_shake_ends_with_the_battle() -> void:
	_effects.shake(1)
	await wait_process_frames(2)
	var viewport := get_viewport()
	assert_ne(viewport.canvas_transform.origin, Vector2.ZERO)
	_effects.get_parent().remove_child(_effects)
	assert_eq(viewport.canvas_transform.origin, Vector2.ZERO)
	add_child(_effects)


# Given a player who asked for less motion,
# when a heart is torn out,
# then the screen does not shake, flash, slow down or get blood on its glass.
func test_calm_player_gets_no_shake() -> void:
	Effects.calm = true
	_effects.play(Cue.new(&"heart_torn", [HERE]))
	await wait_process_frames(2)
	assert_eq(get_viewport().canvas_transform.origin, Vector2.ZERO)
	assert_eq(_effects.get_node("Glass/Smears").get_child_count(), 0)
	assert_eq(_effects.get_node("Glass/Light").color.a, 0.0)
	assert_eq(Engine.time_scale, 1.0)
