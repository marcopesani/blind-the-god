extends GutTest
## The window that shows what a mark does.

const LONGEST := 60.0
## Of the window on a long phone, a short one and a tablet.
const SIZES: Array[Vector2] = [Vector2(982, 820), Vector2(982, 470), Vector2(1100, 480)]

var _was_calm := Effects.calm


func after_each() -> void:
	Engine.time_scale = 1
	Effects.calm = _was_calm


# Given every mark,
# when its sample is thrown without it and with it,
# then the eye lands on its target, and what it counts is more with it. Or it has a still and two different numbers.
func test_every_mark_changes_what_its_sample_counts() -> void:
	for mark in Mark.all():
		var face := Content.mark(mark)
		if face.sample:
			var with := Trial.new(Mark.named(mark), true)
			if not face.sample.card:
				assert_eq(PackedInt32Array([with.casts[0].cell]), face.sample.cells_of(Sample.TARGET), "%s hits its target" % mark)
			assert_gt(with.count, Trial.new(Mark.named(mark), false).count, mark)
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
# when the window has shown it without the mark and with it,
# then each time exactly what the rules say is gone, rotten or hurt, gold rings mark what only the mark reached,
# and then it starts again with everything in its place.
func test_the_window_shows_what_the_rules_say() -> void:
	Effects.calm = false
	Engine.time_scale = 4
	var watched: Array[Watched] = []
	for mark in Mark.all():
		if Content.mark(mark).sample:
			watched.append(Watched.new(_open(mark)))
	await wait_until(func() -> bool: return watched.all(func(one: Watched) -> bool: return one.starts >= 3), LONGEST)
	for one in watched:
		var name := one.vision.mark.name
		assert_gte(one.starts, 3, "%s starts again" % name)
		assert_eq(one.wrong_starts, 0, "%s: everything is there before the throw" % name)
		assert_eq(one.changed, [_changes(one.vision.without), _changes(one.vision.with)], name)
		assert_eq(one.rings, [0, _gains(one.vision)], "%s: rings" % name)


# Given a player who wants no shakes and flashes,
# when a mark is shown,
# then nothing is thrown, but the results and the rings come.
func test_a_calm_window_throws_nothing() -> void:
	Effects.calm = true
	Engine.time_scale = 4
	var one := Watched.new(_open(&"web"))
	var has_flown := [false]
	await wait_until(func() -> bool:
		has_flown[0] = has_flown[0] or one.vision.get_node("View/Stage/Thrown").is_flying() or one.vision.get_node("View/Stage/Show").is_playing()
		return one.starts >= 3, LONGEST)
	assert_false(has_flown[0])
	assert_eq(one.changed, [_changes(one.vision.without), _changes(one.vision.with)])
	assert_eq(one.rings, [0, _gains(one.vision)])


# Given a long phone, a short one and a tablet,
# when any mark is shown,
# then all its eyes are in the window, below the words and above the ledger.
func test_every_sample_fits_in_the_window() -> void:
	for mark in Mark.all():
		if not Content.mark(mark).sample:
			continue
		var vision := _open(mark)
		for window in SIZES:
			vision.size = window
			var ledger: Ledger = vision.get_node("View/Ledger")
			var top: float = vision.get_node("View/Phase").offset_bottom
			var bottom := window.y - ledger.height() * ledger.scale.y
			var stage: Stage = vision.get_node("View/Stage")
			var body := vision.with.night.body
			for cell in body.hue.size():
				if not body.is_empty(cell):
					var eye := Rect2(stage.transform * Stage.at(body.centre(cell)), Vector2.ZERO).grow(EyeView.RADIUS * stage.scale.x)
					if not Rect2(0, top, window.x, bottom - top).encloses(eye):
						fail_test("%s: %s is not in the window of %s" % [mark, eye, window])
						break
			assert_lte(ledger.width() * ledger.scale.x, window.x, mark)


## The eyes that are gone or have another colour after the throw.
func _changes(trial: Trial) -> Array:
	var start := trial.night.body
	return range(start.hue.size()).filter(func(cell: int) -> bool:
		return not start.is_empty(cell) and trial.left[-1].hue[cell] != start.hue[cell])


## How many eyes and hearts only the mark reaches, or hits harder.
func _gains(vision: Vision) -> int:
	return vision.with.reached.keys().filter(func(cell: int) -> bool:
		return not vision.without.reached.has(cell) or vision.with.wounds.get(cell, 0) > vision.without.wounds.get(cell, 0)).size()


func _open(mark: StringName) -> Vision:
	var vision: Vision = load("res://game/descent/vision.tscn").instantiate()
	vision.mark = Mark.named(mark)
	vision.size = SIZES[0]
	add_child_autofree(vision)
	return vision


## Remembers what a window shows before and after its throws.
class Watched:
	var vision: Vision
	var starts := 0
	var wrong_starts := 0
	## For each throw: the cells that are not as they were, and how many gold rings there are.
	var changed: Array = []
	var rings: Array = []

	func _init(what: Vision) -> void:
		vision = what
		vision.waiting.connect(_on_waiting)
		vision.shown.connect(_on_shown)

	func _on_waiting() -> void:
		starts += 1
		wrong_starts += int(not _changed().is_empty())

	func _on_shown() -> void:
		if changed.size() < 2:
			changed.append(_changed())
			rings.append(vision.get_node("View/Stage/Guide").gold.size())

	func _changed() -> Array:
		var body: BodyView = vision.get_node("View/Stage/Shaft/Body")
		var start := (vision.without if starts % 2 else vision.with).night.body
		return range(start.hue.size()).filter(func(cell: int) -> bool:
			return not start.is_empty(cell) and body.hue_of(cell) != start.hue[cell])
