class_name Trial
extends RefCounted
## The throw of a [Sample], played by the real rules with the mark or without it.

## Rows from the roof to the lowest row of every sample.
const DEPTH := 11
## Radians between two tries to hit the target.
const AIM_STEP := PI / 180

## The night before the throw.
var night: DescentNight
## The throw, and a second one if the mark gives it.
var casts: Array[Cast] = []
## What is left of the sample after each throw, before the body closes.
var left: Array[Body] = []
## Every cell of the sample where something dies, becomes rot or is hit.
var reached: Dictionary[int, bool] = {}
## Hits that each heart took.
var wounds: Dictionary[int, int] = {}
## What [member Sample.counts] asks for.
var count := 0
## What is left after the throw.
var candles: int
var blood: int
var rage: int
var charge: int


func _init(mark: Mark, has_mark: bool) -> void:
	var sample := Content.mark(mark.name).sample
	night = _prepare(sample, mark, has_mark)
	var played := _prepare(sample, mark, has_mark)
	var angle := _aim(night.body, sample)
	var first := played.plan(angle)
	_note(first)
	var landing := played.land(first)
	var twin := played.plan_twin(first, angle)
	if twin:
		_note(twin)
		played.land(twin)
	candles = 0 if landing.turn else played.candles
	blood = played.blood
	rage = mini(int(DescentNight.RAGE), int(played.rage))
	charge = played.charge
	count = _counted(sample.counts, played)


static func _prepare(sample: Sample, mark: Mark, has_mark: bool) -> DescentNight:
	var marks := Marks.new()
	if mark.magic != Magic.NONE:
		_teach(marks, mark.magic, 1)
	for hue in mark.needs:
		_teach(marks, hue, mark.needs[hue])
	if has_mark:
		marks.add(mark.name)
	var body := sample.body()
	if marks.sum(Mark.Gift.DYE):
		for cell in sample.cells_of(Sample.PAINTED):
			body.hue[cell] = marks.strongest_magic()
	var made := DescentNight.new(Chamber.of(1), marks, sample.links, Dice.new(1), body)
	made.body.drop = DEPTH - sample.rows.size()
	made.size_at_start = 0      # so little is there that it would all come down
	made.hearts_at_start += sample.dead_hearts
	made.loaded = sample.loaded
	made.charge = mini(DescentNight.MOST_CHARGE + marks.sum(Mark.Gift.PATIENCE), sample.stuck_throws)
	made.last_falls = sample.last_falls
	made.eaten = sample.eaten
	made.rage = maxf(made.rage, sample.rage)
	made.blood = sample.blood
	if sample.candles:
		made.candles = sample.candles
	if sample.card:
		var card := Card.named(sample.card)
		made.deck.hand.append(card)
		made.arm(card)
	return made


## The middle one of all angles that bring the eye to the target. A card flies straight at it.
static func _aim(body: Body, sample: Sample) -> float:
	var target := sample.cells_of(Sample.TARGET)
	if sample.card:
		return (Board.CANNON - body.centre(target[0])).angle() * -1 + PI if target else PI / 2
	var hits := PackedFloat64Array()
	for i in range(15, 166):
		var flight := body.flight(i * AIM_STEP)
		if target and flight.cell == target[0] and sample.off_wall == (flight.points.size() > 3):
			hits.append(i * AIM_STEP)
	@warning_ignore("integer_division")
	return hits[hits.size() / 2] if hits else PI / 2


static func _teach(marks: Marks, hue: int, level: int) -> void:
	marks.lessons[hue] = Marks.FIRST_LESSON * (2 ** (Marks.DOUBLINGS * level) - 1)


## Before it lands, because the body moves together then.
func _note(cast: Cast) -> void:
	casts.append(cast)
	left.append(cast.body.copy())
	var before := night.body
	for cell in before.hue.size():
		if cast.body.hue[cell] != before.hue[cell] and not before.is_empty(cell):
			reached[cell] = true
		if cast.body.life[cell] < before.life[cell]:
			reached[cell] = true
			wounds[cell] = before.life[cell] - cast.body.life[cell]


func _counted(what: Sample.Count, played: DescentNight) -> int:
	match what:
		Sample.Count.EYES: return _sum(func(cast: Cast) -> int: return cast.total())
		Sample.Count.LINKS: return _sum(func(cast: Cast) -> int: return cast.links())
		Sample.Count.WOUNDS: return _sum(func(cast: Cast) -> int: return cast.wounds)
		Sample.Count.TURNED: return _sum(func(cast: Cast) -> int:
			return cast.waves.reduce(func(turned: int, wave: Cast.Wave) -> int: return turned + wave.turned.size(), 0))
		Sample.Count.STAINED: return _sum(func(cast: Cast) -> int: return cast.stained.size())
		Sample.Count.CANDLES: return candles
		Sample.Count.BLOOD: return blood - night.blood
		Sample.Count.CHARGE: return charge
	return rage


func _sum(of_cast: Callable) -> int:
	return casts.reduce(func(sum: int, cast: Cast) -> int: return sum + of_cast.call(cast), 0)
