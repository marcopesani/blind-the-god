extends GutTest


# Given every card, colour, mark, door and move of the god in the rules,
# when a screen asks how it looks,
# then there is a face with its words.
func test_everything_in_the_rules_has_a_face() -> void:
	for card in Card.all():
		assert_ne(Content.card(card).title, "", card)
	for hue in Magic.NAMES.size():
		assert_ne(Content.eye(hue).title, "", Magic.NAMES[hue])
	var moves: Array[StringName] = [&"barred"]
	for night in range(1, 7):
		moves.append_array(God.moves_of(night))
	for move in moves:
		assert_ne(Content.move(move).cry, "", move)
		assert_ne(Content.move(move).title, "", move)
	for mark in Mark.all():
		assert_ne(Content.mark(mark).title, "", mark)
	for tablet: StringName in Chamber.DOORS + Chamber.SPECIALS + Chamber.RULES + [&"guardian", &"revenge", Descent.GIVE_FERVOR, Descent.TAKE_FERVOR,
			Descent.STAY, Descent.ASHES, Descent.PACT]:
		assert_ne(Content.tablet(tablet).title, "", tablet)


# Given a night with news and a later one without,
# when the news is read,
# then the first has its own lines and the other has one whisper.
func test_later_nights_have_a_whisper() -> void:
	assert_eq(Content.news(1).lines.size(), 2)
	assert_eq(Content.news(40).lines.size(), 1)


# Given three places with three nights each,
# when the nights go on past the last place,
# then the first place comes back.
func test_places_come_back() -> void:
	assert_eq(Content.place(3), Content.place(1))
	assert_ne(Content.place(4), Content.place(1))
	assert_eq(Content.place(10), Content.place(1))
