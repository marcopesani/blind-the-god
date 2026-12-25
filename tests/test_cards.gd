extends GutTest


# Given a column of eyes with a heart in it,
# when the nail is thrown straight up,
# then it destroys the whole line, hits the heart once, and is paid for when it lands.
func test_nail_goes_through_a_whole_line() -> void:
	var night := Table.night(["r...g...r", "....H...", "....g...."])
	var nail := Table.give(night, &"nail")
	night.arm(nail)
	assert_eq(night.blood, Night.BLOOD_START)
	var shot := night.plan(PI / 2)
	assert_eq(shot.struck.size(), 2)
	assert_eq(shot.wounds.values(), [1] as Array[int])
	night.land(shot)
	assert_eq(night.blood, Night.BLOOD_START - Card.named(&"nail").cost)
	assert_null(night.armed)


# Given two pairs of different colours with a gap between them,
# when the mirror eye lands in the gap,
# then both pairs burst.
func test_mirror_eye_matches_every_colour_it_touches() -> void:
	var night := Table.night(["bb.yy..H."])
	night.arm(Table.give(night, &"mirror"))
	night.land(Table.aim_at(night, 2, 0))
	assert_eq(Table.rows(night), [".......H."] as Array[String])


# Given a single eye,
# when the mirror eye lands beside it,
# then it stays and takes its colour.
func test_mirror_eye_that_matches_nothing_takes_a_colour() -> void:
	var night := Table.night(["b......H."])
	night.arm(Table.give(night, &"mirror"))
	night.land(Table.aim_at(night, 1, 0))
	assert_eq(Table.rows(night), ["bb.....H."] as Array[String])


# Given eyes and a heart in three rows,
# when the flies are sent,
# then they eat the eight lowest eyes and no heart, use no candle, and keep the loaded eye.
func test_flies_eat_the_eight_lowest_eyes() -> void:
	var night := Table.night(["rrrrrrrrr", "gggg....", "bbbH....."])
	night.blood = 10
	night.arm(Table.give(night, &"swarm"))
	night.land(night.plan(PI / 2))
	assert_eq(Table.rows(night), [".rrrrrrrr", "........", "...H....."] as Array[String])
	assert_eq([night.candles, night.loaded], [Night.CANDLES, Magic.FIRE])


# Given a hand of three,
# when a throw ends or a card is burned,
# then the hand never has more than three, and an empty place is filled by one card.
func test_hand_holds_three_cards() -> void:
	var night := Night.new(1, Run.FIRST_CARDS, Dice.new(1))
	assert_eq(night.deck.hand.size(), 3)
	night.land(night.plan(1.2))
	assert_eq([night.deck.hand.size(), night.deck.pile.size()], [3, 5])
	night.burn(night.deck.hand[0])
	night.burn(night.deck.hand[0])
	night.land(night.plan(1.2))
	assert_eq([night.deck.hand.size(), night.deck.pile.size()], [2, 4])


# Given a rite in the hand,
# when it is played,
# then its power rises, a card is drawn, and the rite does not come back when the god moves.
func test_rite_stays_until_the_night_ends() -> void:
	var night := Table.night(["r......H."])
	night.deck.pile.append(Card.named(&"dark"))
	night.play(Table.give(night, &"acid"))
	assert_eq(night.power_of(&"acid"), 1)
	assert_eq(night.blood, Night.BLOOD_START - Card.named(&"acid").cost)
	assert_eq(Table.names(night.deck.hand), [&"dark"] as Array[StringName])
	night.deck.new_round()
	assert_eq(night.deck.pile.size() + night.deck.hand.size(), 1)


# Given a used spell, a used card that works once a night, and a burned card,
# when the god has moved,
# then only the spell is back.
func test_only_spells_come_back() -> void:
	var night := Table.night(["r......H."])
	night.play(Table.give(night, &"vein"))
	night.play(Table.give(night, &"dark"))
	night.burn(Table.give(night, &"vein"))
	assert_eq(night.deck.hand.size(), 0)
	night.deck.new_round()
	assert_eq(Table.names(night.deck.hand), [&"vein"] as Array[StringName])


# Given a full flask,
# when more blood comes,
# then it stays at the most it can hold.
func test_flask_has_a_limit() -> void:
	var night := Table.night(["r......H."])
	night.blood = Night.BLOOD_MAX - 2
	night.play(Table.give(night, &"vein"))
	assert_eq(night.blood, Night.BLOOD_MAX)


# Given old bone and one other card in the hand,
# when old bone is played,
# then three new cards come, and both old ones wait for the next round.
func test_old_bone_swaps_the_hand() -> void:
	var night := Table.night(["r......H."])
	for card_name: StringName in [&"fire", &"acid", &"frost", &"bolt"]:
		night.deck.pile.append(Card.named(card_name))
	Table.give(night, &"nail")
	night.play(Table.give(night, &"bone"))
	assert_eq(Table.names(night.deck.hand), [&"bolt", &"frost", &"acid"] as Array[StringName])
	assert_eq(Table.names(night.deck.resting), [&"bone", &"nail"] as Array[StringName])


# Given two burned candles,
# when a new candle and then relight are played,
# then the night has one more candle, and all of them burn.
func test_candle_cards() -> void:
	var night := Table.night(["r......H."])
	night.candles = 3
	night.play(Table.give(night, &"tallow"))
	assert_eq([night.candles, night.candles_full], [4, 6])
	night.play(Table.give(night, &"dark"))
	assert_eq(night.candles, 6)


# Given sharp tools twice,
# when prices are read,
# then each card costs four less, and never less than nothing.
func test_sharp_tools_lower_every_price() -> void:
	var night := Table.night(["r......H."])
	night.blood = 7
	assert_false(night.can_afford(Card.named(&"nail")))
	night.boons[&"needle"] = 2
	assert_eq(night.price(Card.named(&"nail")), 4)
	assert_true(night.can_afford(Card.named(&"nail")))
	assert_eq(night.price(Card.named(&"frost")), 0)


# Given thirst,
# when an eye falls,
# then it gives three blood and not two.
func test_thirst_draws_more_blood_from_falling_eyes() -> void:
	var night := Table.night(["bb.....H.", "g......."], Magic.FROST)
	night.boons[&"thirst"] = 1
	night.land(Table.aim_at(night, 2, 0))
	assert_eq(night.blood, Night.BLOOD_START + 3 + 3)
