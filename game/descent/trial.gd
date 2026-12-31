class_name Trial
extends RefCounted
## The throw of a [Sample], played by the real rules with the mark or without it.

## Rows from the roof to the lowest row of every sample.
const DEPTH := 11

## The night before the throw.
var night: DescentNight
## The throw, and a second one if the mark gives it.
var casts: Array[Cast] = []
## Every cell of the sample where something dies, becomes rot or is hit.
var reached: Dictionary[int, bool] = {}
## Hits that each heart took.
var wounds: Dictionary[int, int] = {}
## What [member Sample.counts] asks for.
var count := 0
## What is left after the throw.
var candles: int
var blood: int


func _init(mark: Mark, has_mark: bool) -> void:
	var sample := Content.mark(mark.name).sample
	night = _prepare(sample, mark, has_mark)
	var played := _prepare(sample, mark, has_mark)
	var first := played.plan(sample.angle)
	_note(first)
	var landing := played.land(first)
	var twin := played.plan_twin(first, sample.angle)
	if twin:
		_note(twin)
		played.land(twin)
	candles = 0 if landing.turn else played.candles
	blood = played.blood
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
		for cell in sample.dyed:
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


static func _teach(marks: Marks, hue: int, level: int) -> void:
	marks.lessons[hue] = Marks.FIRST_LESSON * (2 ** (Marks.DOUBLINGS * level) - 1)


## Before it lands, because the body moves together then.
func _note(cast: Cast) -> void:
	casts.append(cast)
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
	return mini(int(DescentNight.RAGE), int(played.rage))


func _sum(of_cast: Callable) -> int:
	return casts.reduce(func(sum: int, cast: Cast) -> int: return sum + of_cast.call(cast), 0)
