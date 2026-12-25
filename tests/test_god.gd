extends GutTest


# Given one candle left,
# when the throw does not win,
# then the god comes one row closer, the hearts grow three eyes each, and the candles are lit again.
func test_god_moves_when_the_candles_are_out() -> void:
	var night := _woken(&"lean")
	assert_eq(night.board.drop, 1)
	assert_eq(night.candles, night.candles_full)
	assert_eq(night.board.eyes.size(), 3 + 3)


# Given candles that still burn,
# when a throw ends,
# then the god does not move.
func test_god_waits_while_candles_burn() -> void:
	var night := Table.night(["r......H."])
	assert_null(night.land(Table.aim_at(night, 1, 0)).turn)
	assert_eq(night.board.drop, 0)


# Given each move that the god can announce,
# when it moves,
# then that move comes on top of the lean.
func test_announced_move_comes_on_top() -> void:
	assert_eq(_woken(&"grow").board.eyes.size(), 3 + 3 + 5)
	assert_eq(_woken(&"drink").blood, Night.BLOOD_START / 2)
	assert_eq(_woken(&"lunge").board.drop, 2)
	var sewn := _woken(&"sew").board.eyes.values().filter(func(eye: Eye) -> bool: return eye.sewn)
	assert_eq(sewn.size(), 5)
	assert_false(sewn.any(func(eye: Eye) -> bool: return eye.is_heart()))


# Given the iron door,
# when the god should move,
# then it stays, its announced move is still to come, and the candles are lit again.
func test_iron_door_holds_the_god_back_once() -> void:
	var night := Table.night(["r......H."])
	night.play(Table.give(night, &"door"))
	night.intent = &"lunge"
	night.candles = 1
	var landing := night.land(Table.aim_at(night, 1, 0))
	assert_eq(landing.turn.move, &"barred")
	assert_eq([night.board.drop, night.intent, night.candles], [0, &"lunge", night.candles_full])
	night.candles = 1
	night.land(night.plan(1.2))
	assert_eq(night.board.drop, 2)


# Given an eye just above the wire,
# when the god leans in,
# then the night is lost.
func test_eye_past_the_wire_loses_the_night() -> void:
	var night := Table.night(["r......H."])
	night.board.drop = Board.LIMIT - 2
	night.land(Table.aim_at(night, 1, 0))
	assert_eq(night.outcome, Night.Outcome.NONE)
	night.board.add(Eye.new(Vector2i(0, 1), Magic.VOID))
	night.candles = 1
	night.loaded = Magic.VOID
	night.land(Table.aim_at(night, 2, 0))
	assert_eq(night.outcome, Night.Outcome.TAKEN)


# Given hearts close to the wire,
# when they grow eyes,
# then none appears in the last two rows, so growing alone cannot end the night.
func test_nothing_grows_beside_the_wire() -> void:
	var night := Table.night(["r......H."])
	night.board.drop = Board.LIMIT - 4
	night.candles = 1
	night.intent = &"grow"
	night.land(Table.aim_at(night, 1, 0))
	var lowest: int = night.board.eyes.keys().map(func(cell: Vector2i) -> int: return cell.y).max()
	assert_lt(lowest + night.board.drop, Board.LIMIT - 2)


# A night after a throw that put out the last candle, with this move announced.
func _woken(move: StringName) -> Night:
	var night := Table.night(["r......H."])
	night.candles = 1
	night.intent = move
	night.land(Table.aim_at(night, 1, 0))
	return night
