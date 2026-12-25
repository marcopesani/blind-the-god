extends GutTest

const PATH := "user://test_progress.save"

var _file := SaveFile.new(PATH)


func before_each() -> void:
	for ending in ["", ".new", ".old"]:
		if FileAccess.file_exists(PATH + ending):
			DirAccess.remove_absolute(PATH + ending)


# Given a night in which the god has moved, cards were played and hearts were hit,
# when it goes through the file and both games go on with the same throws,
# then both always have the same board, blood, hand and score.
func test_a_restored_night_goes_on_the_same() -> void:
	var before := _progress_in_night(8)
	var rite := Table.give(before.night, &"needle")
	before.night.play(rite)
	before.night.burn(before.night.deck.hand[0])
	_throw(before.night, 7)
	assert_gt(before.night.board.drop, 0)
	_file.write(before.to_data())
	var after := Progress.from_data(_file.read())
	assert_eq(_sight(after.night), _sight(before.night))
	_throw(before.night, 9)
	_throw(after.night, 9)
	assert_eq(_sight(after.night), _sight(before.night))
	assert_eq(after.night.price(Card.named(&"nail")), before.night.price(Card.named(&"nail")))


# Given a climb with a card taken, a deck chosen and a best score,
# when it goes through the file,
# then all of it is there again.
func test_the_climb_is_kept() -> void:
	var before := _progress_in_night(3)
	before.night.score = 4200
	before.night.outcome = Night.Outcome.CLEARED
	before.climb(&"door")
	before.end_night()
	_file.write(before.to_data())
	var after := Progress.from_data(_file.read())
	assert_eq([after.best, after.run.score, after.run.night, after.run.fresh], [4200, 4200, 4, &"door"])
	assert_eq(after.run.cards, before.run.cards)
	assert_eq(after.run.deck, before.run.deck)
	assert_null(after.night)


# Given a won night,
# when the game is closed before a card is taken and opens again,
# then the same three cards are offered.
func test_closing_the_game_does_not_change_the_offer() -> void:
	var before := _progress_in_night(3)
	before.night.outcome = Night.Outcome.CLEARED
	var offer := before.offer()
	_file.write(before.to_data())
	assert_eq(Progress.from_data(_file.read()).offer(), offer)


# Given two saves,
# when the newest file is cut short, changed in one byte, or empty,
# then the save before it is read.
func test_a_damaged_file_gives_the_save_before() -> void:
	_file.write({ best = 1 })
	_file.write({ best = 2 })
	var whole := FileAccess.get_file_as_bytes(PATH)
	assert_eq(_file.read(), { best = 2 })
	var changed := whole.duplicate()
	changed[-3] ^= 1
	for bytes: PackedByteArray in [whole.slice(0, -5), changed, PackedByteArray()]:
		_put(PATH, bytes)
		assert_eq(_file.read(), { best = 1 })


# Given a phone that stopped after the old save was moved away and before the new one took its name,
# when the game opens,
# then the new save is read.
func test_a_write_that_was_cut_off_loses_nothing() -> void:
	_file.write({ best = 1 })
	_file.write({ best = 2 })
	DirAccess.rename_absolute(PATH, PATH + ".new")
	assert_eq(_file.read(), { best = 2 })


# Given no file, or only damaged ones,
# when the game opens,
# then a new climb starts.
func test_without_a_good_file_a_new_game_starts() -> void:
	assert_eq(Progress.from_data(_file.read()).run.cards, Run.FIRST_CARDS)
	_put(PATH, "nonsense that is longer than the seal of a file".to_utf8_buffer())
	_put(PATH + ".old", PackedByteArray())
	var fresh := Progress.from_data(_file.read())
	assert_eq([fresh.run.night, fresh.best, fresh.night], [1, 0, null])


# Given a file from an older version, which did not know the deck and the barred turns, and had a card
# that no longer exists,
# when it is read,
# then the climb goes on without that card, and the night with it starts again.
func test_an_older_file_can_be_read() -> void:
	var data := _progress_in_night(5).to_data()
	data.run.erase("deck")
	data.night.erase("barred")
	assert_eq(Progress.from_data(data).night.barred, 0)
	assert_eq(Progress.from_data(data).run.deck, Run.FIRST_CARDS)
	data.run.cards.append(&"card_that_was_removed")
	var progress := Progress.from_data(data)
	assert_eq([progress.run.night, progress.run.cards, progress.night], [5, Run.FIRST_CARDS, null])


func _progress_in_night(number: int) -> Progress:
	var progress := Progress.new()
	progress.chance = Dice.new(number)
	progress.run.night = number
	progress.start_night(progress.run.cards)
	return progress


## Throws in many directions, as long as the night goes on.
func _throw(night: Night, count: int) -> void:
	for i in count:
		if night.outcome == Night.Outcome.NONE:
			night.land(night.plan(0.5 + i * 0.7 - floorf(i * 0.7 / 2.2) * 2.2))


func _sight(night: Night) -> Array:
	return [Table.rows(night), night.board.drop, night.board.hearts().map(func(heart: Eye) -> int: return heart.life),
			night.blood, night.candles, night.score, night.intent, night.loaded, night.next, night.outcome,
			Table.names(night.deck.hand), Table.names(night.deck.pile), Table.names(night.deck.resting), night.boons]


func _put(path: String, bytes: PackedByteArray) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
