extends GutTest
## The window that shows what a mark does.

const LONGEST := 40.0

var _was_calm := Effects.calm


func after_each() -> void:
	Engine.time_scale = 1
	Effects.calm = _was_calm


# Given every mark,
# when its sample is thrown without it and with it,
# then what it counts is more with it, or it has a still picture and two different numbers.
func test_every_mark_changes_what_its_sample_counts() -> void:
	for mark in Mark.all():
		var face := Content.mark(mark)
		if face.sample:
			assert_gt(Trial.new(Mark.named(mark), true).count, Trial.new(Mark.named(mark), false).count, mark)
		else:
			assert_ne(face.before, face.after, mark)
			assert_ne(face.counted, "", mark)
			assert_true(ResourceLoader.exists(Vision.STILLS % mark), mark)


# Given the stills of the marks that no throw can show,
# when the rules are asked for the same numbers,
# then they agree.
func test_stills_tell_the_truth() -> void:
	for has_mark: bool in [false, true]:
		var owned: Array[StringName] = []
		if has_mark:
			owned = [&"candle", &"needle"]
		var night := DescentNight.new(Chamber.of(1), Table.marks(owned), 0, Dice.new(1))
		var candle := Content.mark(&"candle")
		var needle := Content.mark(&"needle")
		assert_eq(night.candles_full, candle.after if has_mark else candle.before)
		assert_eq(night.price(Card.named(&"nail")), needle.after if has_mark else needle.before)


# Given every mark with a throw,
# when the window has shown it,
# then exactly what had a ring is dead, rotten or hurt, and after a while everything is there again.
func test_the_window_keeps_the_promise_of_its_rings() -> void:
	Effects.calm = false
	Engine.time_scale = 4
	var watched: Array[Watched] = []
	for mark in Mark.all():
		if Content.mark(mark).sample:
			watched.append(Watched.new(_open(mark)))
	await wait_until(func() -> bool:
		watched.map(func(one: Watched) -> void: one.look())
		return watched.all(func(one: Watched) -> bool: return one.is_back), LONGEST)
	for one in watched:
		var trial := one.vision.with
		assert_true(one.is_back, "%s is there again" % one.vision.mark.name)
		for cell in trial.reached:
			assert_true(cell in one.changed or cell in trial.wounds, "%s: %d had a ring" % [one.vision.mark.name, cell])
		for cell in one.changed:
			assert_true(cell in trial.reached, "%s: %d had no ring" % [one.vision.mark.name, cell])


# Given a player who wants no shakes and flashes,
# when a mark is shown,
# then nothing is thrown, and the rings are there.
func test_a_calm_window_only_shows_rings() -> void:
	Effects.calm = true
	var vision := _open(&"web")
	var before := vision.with.night.body.count()
	await wait_seconds(Vision.LOOK_SECONDS + 1)
	assert_false(vision.get_node("View/Stage/Thrown").is_flying())
	assert_eq(vision.get_node("View/Stage/Shaft/Body").alive().size(), before)
	var guide: TrialGuide = vision.get_node("View/Stage/Guide")
	assert_eq([guide.gold.size(), guide.pale.size()], [vision.with.reached.size() - vision.without.reached.size(), vision.without.reached.size()])


func _open(mark: StringName) -> Vision:
	var vision: Vision = load("res://game/descent/vision.tscn").instantiate()
	vision.mark = Mark.named(mark)
	vision.size = Vector2(980, 770)
	add_child_autofree(vision)
	return vision


## Remembers the last thing that a window showed before everything came back.
class Watched:
	var vision: Vision
	var changed: Array
	var is_back := false

	func _init(what: Vision) -> void:
		vision = what

	func look() -> void:
		if is_back:
			return
		var body: BodyView = vision.get_node("View/Stage/Shaft/Body")
		var start := vision.with.night.body
		var now := range(start.hue.size()).filter(func(cell: int) -> bool:
			return not start.is_empty(cell) and body.hue_of(cell) != start.hue[cell])
		if vision.get_node("View/Stage/Show").is_playing():
			changed = now
		elif changed and now.is_empty():
			is_back = true
