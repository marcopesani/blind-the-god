class_name DescentGod
extends RefCounted
## The god's turn in the descent. It comes down, and every heart near the screen grows new eyes around itself.
## The move that it announced comes on top.

const GROWTH := 3
## More growth on nights with the rule, and when the god chooses to grow.
const FAST_GROWTH := 4
const MOVE_GROWTH := 5
const STITCHES := 5


class Move:
	## The move that it had announced, or "barred" when the iron door held it back.
	var name: StringName
	var grown := PackedInt32Array()
	var sewn := PackedInt32Array()


static func moves_of(act: int) -> Array[StringName]:
	match act:
		0: return [&"grow", &"lean"]
		1: return [&"grow", &"lean", &"sew", &"drink"]
	return [&"grow", &"lean", &"sew", &"drink", &"lunge"]


static func foretell(act: int, chance: Dice) -> StringName:
	var moves := moves_of(act)
	return moves[chance.below(moves.size())]


static func act(night: DescentNight, chance: Dice) -> Move:
	var turn := Move.new()
	if night.barred > 0:
		night.barred -= 1
		turn.name = &"barred"
		return turn
	turn.name = night.intent
	night.body.drop += _way_down(night.chamber, turn.name)
	turn.grown = _grow(night, chance, GROWTH + (FAST_GROWTH if night.chamber.has(&"grow") else 0))
	match turn.name:
		&"grow": turn.grown.append_array(_grow(night, chance, MOVE_GROWTH))
		&"sew": turn.sewn = _sew(night.body, chance)
		&"drink": night.blood /= 2
	night.intent = foretell(night.chamber.act, chance)
	return turn


static func _way_down(chamber: Chamber, move: StringName) -> int:
	var rows := 1 + int(chamber.has(&"lean")) + int(chamber.is_guardian and chamber.heat >= 2) + int(chamber.heat >= 6) + int(move == &"lunge")
	return mini(rows, 3 if chamber.heat >= 6 else 2)


## New eyes in the free cells around each heart, at most this many for each. Hearts far above do not grow.
static func _grow(night: DescentNight, chance: Dice, most: int) -> PackedInt32Array:
	var body := night.body
	var grown := PackedInt32Array()
	for heart in body.hearts():
		if Body.row_of(heart) + body.drop < -2:
			continue
		var free: Dictionary[int, bool] = {}
		for bed in PackedInt32Array([heart]) + body.within([heart], 1):
			for cell in body.around(bed):
				if body.is_empty(cell) and Body.row_of(cell) + body.drop < Board.LIMIT - 2:
					free[cell] = true
		for cell: int in free.keys().slice(0, most):
			body.hook[cell] = 0
			body.put(cell, chance.below(night.chamber.hues))
			grown.append(cell)
	return grown


static func _sew(body: Body, chance: Dice) -> PackedInt32Array:
	var open := range(maxi(0, -body.drop) * Body.COLS, body.hue.size()).filter(func(cell: int) -> bool:
		return body.is_eye(cell) and not body.sewn[cell])
	chance.shuffle(open)
	var chosen := PackedInt32Array(open.slice(0, STITCHES))
	for cell in chosen:
		body.sewn[cell] = 1
	return chosen
