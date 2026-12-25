extends GutTest

const PROTOTYPE_HEARTS: Array[Vector2i] = [Vector2i(2, 1), Vector2i(6, 2), Vector2i(1, 3)]


# Given a night that was lost,
# when it is played again with other luck,
# then the board is the same.
func test_a_night_always_has_the_same_board() -> void:
	var boards: Array = [1, 2].map(func(luck: int) -> Array[String]:
		return Table.rows(Night.new(5, Run.FIRST_CARDS, Dice.new(luck))))
	assert_eq(boards[0], boards[1])


# Given the browser prototype, where night VIII has two hearts exactly two eyes apart or more,
# when the same night starts here,
# then its hearts are in the same cells.
func test_hearts_are_where_the_prototype_put_them() -> void:
	var cells: Array[Vector2i] = []
	for heart in Night.new(8, Run.FIRST_CARDS, Dice.new(1)).board.hearts():
		cells.append(heart.cell)
	assert_eq(cells, PROTOTYPE_HEARTS)


# Given any of the first 30 nights,
# when it starts,
# then nothing hangs loose, nothing is past the wire, and the hearts are as many as the night asks.
func test_every_night_starts_playable() -> void:
	var wrong: Array[int] = []
	for number in range(1, 31):
		var board := Night.new(number, Run.FIRST_CARDS, Dice.new(1)).board
		var hearts := 1 if number < 2 else 2 if number < 6 else 3 if number < 11 else 4
		if board.loose_eyes() or board.is_past_wire() or board.hearts().size() != hearts:
			wrong.append(number)
	assert_eq(wrong, [] as Array[int])


# Given many offers after night I, for a player with three nails,
# when the cards are offered,
# then there are three different ones, at least one is new, none is a fourth nail,
# and none is for a colour that night II does not have.
func test_offers_are_useful() -> void:
	var run := Run.new()
	run.cards.append(&"nail")
	var wrong: Array[Array] = []
	for luck in 100:
		var offer := run.offer(Dice.new(luck))
		var is_new := offer.any(func(card: StringName) -> bool: return card not in run.cards)
		var is_distinct := offer.size() == 3 and offer.all(func(card: StringName) -> bool: return offer.count(card) == 1)
		var is_useless := &"nail" in offer or &"rot" in offer or &"void" in offer
		if not is_new or not is_distinct or is_useless:
			wrong.append(offer)
	assert_eq(wrong, [] as Array[Array])


# Given nine cards after the first night,
# when a deck is made,
# then it needs exactly eight cards, and only cards that the player owns.
func test_deck_has_eight_owned_cards() -> void:
	var run := Run.new()
	run.cards.append(&"door")
	assert_false(run.can_use(run.cards))
	assert_true(run.can_use(run.cards.slice(1)))
	var with_two_doors := run.cards.slice(2)
	with_two_doors.append(&"door")
	assert_false(run.can_use(with_two_doors))


# Given a night that was won,
# when the player takes a card and goes up,
# then the next night starts with the score, and the card is owned.
func test_climbing_keeps_the_score_and_the_card() -> void:
	var run := Run.new()
	var night := run.start_night(run.cards, Dice.new(1))
	night.score = 740
	night.outcome = Night.Outcome.CLEARED
	run.climb(night, &"door")
	assert_has(run.cards, &"door")
	var above := run.start_night(run.cards.slice(1), Dice.new(1))
	assert_eq([above.number, above.score], [2, 740])
