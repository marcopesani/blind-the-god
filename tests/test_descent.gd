extends GutTest

## The first nights of each kind.
const GUARDIAN := 7
const REVENGE := 11


# Given a descent with some power,
# when a night is lost,
# then the same night starts again with fewer eyes and longer chains, and no mark is gone.
func test_a_defeat_takes_no_power() -> void:
	var descent := _at(5)
	descent.marks.add(&"glass")
	descent.fervor = 6
	descent.start_night()
	var eyes := descent.night.body.count()
	var links := descent.night.links
	_end(descent, Vigil.Outcome.TAKEN)
	assert_eq([descent.number, descent.marks.level_of(&"glass"), descent.steps.size()], [5, 1, 0])
	assert_lt(descent.night.body.count(), eyes)
	assert_gt(descent.night.links, links)
	assert_eq(descent.night.outcome, Vigil.Outcome.NONE)
	_end(descent, Vigil.Outcome.CLEARED)
	assert_eq(descent.fervor, 3)


# Given a night that is lost again and again,
# when it starts once more,
# then one heart is always left to kill.
func test_a_heart_is_always_left() -> void:
	var descent := _at(GUARDIAN)
	descent.start_night()
	for defeat in 15:
		_end(descent, Vigil.Outcome.TAKEN)
		assert_gt(descent.night.body.hearts().size(), 0)


# Given a night won at the first try,
# when the player takes a mark,
# then it is theirs, the danger is higher, and the next night comes.
func test_a_victory_gives_a_mark() -> void:
	var descent := _at(1)
	descent.start_night()
	_end(descent, Vigil.Outcome.CLEARED)
	assert_eq([descent.steps[0], descent.options.size(), descent.fervor], [Descent.REWARD, Descent.MORE_OPTIONS, 1])
	var mark := descent.options[0]
	descent.choose(mark)
	assert_eq([descent.marks.level_of(mark), descent.number, descent.steps.size()], [1, 2, 0])


# Given a guardian that died,
# when the player gets a reward,
# then the first one is a relic, and all chains are longer from now on.
func test_a_guardian_leaves_a_relic_and_a_link() -> void:
	var descent := _at(GUARDIAN)
	descent.start_night()
	_end(descent, Vigil.Outcome.CLEARED)
	assert_eq(descent.links, 2)
	assert_true(descent.options.all(func(mark: StringName) -> bool: return Mark.named(mark).kind == Mark.Kind.RELIC))


# Given an old guardian that came back and died,
# when the player gives their fervour to the altar,
# then there is one more relic to choose. When they take more fervour, there is not.
func test_the_altar_trades_fervour() -> void:
	for side: StringName in [Descent.GIVE_FERVOR, Descent.TAKE_FERVOR]:
		var descent := _at(REVENGE)
		descent.fervor = 5
		descent.start_night()
		_end(descent, Vigil.Outcome.CLEARED)
		descent.choose(descent.options[0])
		assert_eq(descent.steps[0], Descent.ALTAR)
		descent.choose(side)
		if side == Descent.GIVE_FERVOR:
			assert_eq([descent.fervor, descent.steps[0]], [0, Descent.REWARD])
		else:
			assert_eq([descent.fervor, descent.number], [6 + Descent.ALTAR_FERVOR, REVENGE + 1])


# Given a plain night won with two throws,
# when the player has taken the reward,
# then the floor opens: one relic more, and one night is skipped.
func test_a_fast_victory_skips_a_night() -> void:
	var descent := _at(1)
	descent.start_night()
	_end(descent, Vigil.Outcome.CLEARED, 2)
	descent.choose(descent.options[0])
	assert_eq(descent.steps[0], Descent.PLUNGE)
	descent.choose(descent.options[0])
	assert_eq(descent.number, 3)


# Given a night before a guardian won with two throws,
# when the player goes on,
# then the guardian is not skipped.
func test_a_guardian_is_never_skipped() -> void:
	var descent := _at(GUARDIAN - 1)
	descent.start_night()
	_end(descent, Vigil.Outcome.CLEARED, 1)
	while descent.steps:
		descent.choose(descent.options[0])
	assert_eq(descent.number, GUARDIAN)


# Given two doors,
# when the player goes through one,
# then the next night has that door, and the reward is the one that it promised.
func test_a_door_keeps_its_promise() -> void:
	var descent := _at(3)
	descent.start_night()
	_end(descent, Vigil.Outcome.CLEARED)
	while descent.steps[0] != Descent.DOORS:
		descent.choose(descent.options[0])
	var door := descent.options[1]
	var promised := descent.door_rewards[door]
	descent.choose(door)
	descent.start_night()
	assert_eq([descent.night.chamber.door, descent.reward, descent.night.number], [door, promised, 4])


# Given a game that is closed in the middle of a night or of a choice,
# when it opens again,
# then the same throw has the same end, and the same options are there.
func test_a_restart_changes_nothing() -> void:
	var descent := _at(9)
	descent.marks.add(&"echo")
	descent.start_night()
	descent.night.land(descent.night.plan(1.2))
	var again := _restart(descent)
	assert_eq(again.night.plan(1.9).total(), descent.night.plan(1.9).total())
	descent.night.land(descent.night.plan(1.9))
	again.night.land(again.night.plan(1.9))
	assert_eq(again.to_data(), descent.to_data())
	_end(descent, Vigil.Outcome.CLEARED)
	while descent.steps:
		again = _restart(descent)
		assert_eq([again.steps, again.options], [descent.steps, descent.options])
		descent.choose(descent.options[0])
		again.choose(again.options[0])
		assert_eq(again.to_data(), descent.to_data())


# Given a player at any night, with everything that they chose before,
# when marks are offered,
# then there are always three, all are different, none is above the player's level,
# and none was in the last offer as long as there are others.
func test_offers_never_run_dry() -> void:
	var wrong: Array[String] = []
	for luck in 2:
		var descent := _at(1, luck)
		while descent.number < 50:
			descent.start_night()
			descent.marks.lessons.fill(descent.number * 100.0)
			_end(descent, Vigil.Outcome.CLEARED)
			while descent.steps:
				if descent.steps[0] in [Descent.REWARD, Descent.SECOND_REWARD, Descent.PLUNGE] and descent.options.size() < 3:
					wrong.append("night %d has only %s" % [descent.number, descent.options])
				for option in descent.options:
					if descent.options.count(option) > 1:
						wrong.append("night %d offers %s twice" % [descent.number, option])
					if option in Mark.all() and Mark.named(option).first_night > descent.number:
						wrong.append("night %d offers %s too early" % [descent.number, option])
				descent.choose(descent.options[0])
	assert_eq(wrong, [] as Array[String])


# Given a magic without a level,
# when marks are offered,
# then none is a form of it or an evolution that needs it.
func test_forms_need_their_magic() -> void:
	var early: Array[StringName] = []
	for luck in 40:
		for mark_name in Offers.marks(&"magic", 4, 30, Marks.new(), [], Dice.new(luck)):
			if Mark.named(mark_name).kind in [Mark.Kind.FORM, Mark.Kind.EVOLUTION]:
				early.append(mark_name)
	assert_eq(early, [] as Array[StringName])


# Given the guardians of the first three acts,
# when they die,
# then only the third one leads to the crossroads.
func test_the_crossroads_come_with_the_third_guardian() -> void:
	for act: int in [1, 2, 3]:
		var descent := _at(GUARDIAN * act)
		descent.start_night()
		_end(descent, Vigil.Outcome.CLEARED)
		assert_eq(Descent.FATE in descent.steps, act == 3)


# Given a player with a stigma from before,
# when they burn to ashes and keep one more mark,
# then the first night comes back with both, at their levels, and nothing else.
func test_ashes_keep_one_more_mark_for_ever() -> void:
	var descent := _at_the_crossroads()
	descent.stigmata = { &"candle": 1 }
	for mark: StringName in [&"candle", &"glass", &"glass"]:
		descent.marks.add(mark)
	descent.marks.lessons[Magic.FIRE] = 1e6
	descent.choose(Descent.ASHES)
	assert_eq(descent.options, [&"glass"] as Array[StringName])
	descent = _restart(descent)
	descent.choose(&"glass")
	descent = _restart(descent)
	assert_eq(descent.marks.owned().map(func(mark: Mark) -> Array: return [mark.name, mark.level]), [[&"glass", 2], [&"candle", 1]])
	assert_eq([descent.number, descent.links, descent.fervor, descent.steps.size(), descent.marks.power_of(Magic.FIRE)], [1, 1, 0, 0, 0])
	descent.start_night()
	assert_eq(descent.night.number, 1)


# Given a pact, which gave an evolution to a player whose magic is weak,
# when the next night is lost, also after a restart,
# then the descent is over: the first night comes back with the stigmata only.
func test_a_pact_ends_with_a_defeat() -> void:
	var descent := _at_the_crossroads()
	descent.stigmata = { &"candle": 1 }
	descent.choose(Descent.PACT)
	descent.choose(&"inferno")
	assert_eq([descent.marks.level_of(&"inferno"), descent.steps[0]], [1, Descent.DOORS])
	descent.choose(descent.options[0])
	descent.start_night()
	descent = _restart(descent)
	_end(descent, Vigil.Outcome.TAKEN)
	assert_eq([descent.number, descent.marks.level_of(&"inferno"), descent.marks.level_of(&"candle"), descent.is_bound], [1, 0, 1, false])


func _at_the_crossroads() -> Descent:
	var descent := _at(GUARDIAN * 3)
	descent.steps = [Descent.REWARD, Descent.FATE, Descent.DOORS]
	descent.choose(&"needle")
	descent.marks = Marks.new()
	return descent


func _at(number: int, luck := 1) -> Descent:
	var descent := Descent.new()
	descent.chance = Dice.new(luck)
	descent.number = number
	return descent


func _end(descent: Descent, outcome: Vigil.Outcome, throws := 9) -> void:
	descent.night.throws = throws
	descent.night.outcome = outcome
	descent.end_night()


func _restart(descent: Descent) -> Descent:
	return Descent.from_data(bytes_to_var(var_to_bytes(descent.to_data())))
