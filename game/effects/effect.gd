class_name Effect
extends Node2D
## What one cue looks like. Its children are the parts: films, sprays, a shake and so on.
## Each part has [code]where[/code] and [code]play(cue, effects)[/code], and removes itself when it is over.

## Where a part appears. With EACH, there is one copy of it for every point. A cue without points is
## for the whole screen, so its parts appear in the middle.
enum Where { FIRST_POINT, EACH_POINT, EACH_TARGET, MIDDLE }


func play(cue: Cue, effects: Effects) -> void:
	for part: Node2D in get_children():
		var offset := part.position
		var places := _places(part.get(&"where"), cue)
		if places.is_empty():
			part.free()
		for i in places.size():
			var copy := part if i == places.size() - 1 else part.duplicate() as Node2D
			if copy != part:
				add_child(copy)
			copy.position = places[i] + offset
			copy.tree_exited.connect(_leave_when_empty, CONNECT_DEFERRED)
			copy.play(cue, effects)
	_leave_when_empty()


static func _places(where: Where, cue: Cue) -> PackedVector2Array:
	if cue.points.is_empty():
		return [Vector2(Stage.WIDTH, Stage.HEIGHT) / 2]
	match where:
		Where.EACH_POINT: return cue.points
		Where.EACH_TARGET: return cue.targets
		Where.MIDDLE:
			var sum := Vector2.ZERO
			for point in cue.points:
				sum += point
			return [sum / cue.points.size()]
	return cue.points.slice(0, 1)


func _leave_when_empty() -> void:
	if get_child_count() == 0 and not is_queued_for_deletion():
		queue_free()
