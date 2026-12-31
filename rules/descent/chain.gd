class_name Chain
extends RefCounted
## What a throw sets off. A magic kills eyes, and when one wave kills enough eyes of one colour, the magic of
## that colour goes off in the next wave. It ends when nothing catches fire, or when its links are used up.

## Eyes of one colour that light its magic. Each wave needs one more than the wave before it.
const KINDLING := 3
## A chain of nothing but fire and pairs needs this many.
const LEAST_KINDLING := 2
## Eyes from which a magic goes off when the chain lights it: the highest ones.
const SOURCES := 3
## Eyes that rot can spread from.
const ROT_SOURCES := 12
const RAGE_LINKS := 3
## The body comes down when less than this share of it is left. After [constant PATIENCE] throws the share grows.
const COLLAPSE := 0.12
const COLLAPSE_LATER := 0.03
const PATIENCE := 10

var night: DescentNight
var marks: Marks
var cast: Cast
## The body as it is now in the chain.
var body: Body
## Waves of magic that can still come.
var left := 0
## Hits on hearts in the wave that is going on.
var blows: Dictionary[int, int] = {}

var _emptied := PackedInt32Array()
var _echoes: int
var _sources: int
var _kindling: int


func _init(of_night: DescentNight, of_cast: Cast) -> void:
	night = of_night
	marks = night.marks
	cast = of_cast
	body = night.body.copy()
	cast.body = body
	_echoes = marks.sum(Mark.Gift.ECHOES)
	_sources = SOURCES + marks.sum(Mark.Gift.SOURCES)
	_kindling = KINDLING - int(cast.is_raging) - marks.sum(Mark.Gift.KINDLING)
	left = 1 + night.links + night.charge + marks.sum(Mark.Gift.LINKS) + (RAGE_LINKS if cast.is_raging else 0)
	for mark in marks.owned():
		left += mark.links(night, cast)
		_kindling -= mark.kindling(night)
	left = mini(left, cast.most_links)
	_kindling = maxi(LEAST_KINDLING, _kindling)


## The groups that the thrown eye made go off. Their own cells die first.
func burst(groups: Array[Cast.Burst]) -> void:
	var wave := Cast.Wave.new()
	for group in groups:
		for cell in group.cells:
			if body.is_eye(cell):
				wave.killed.append(cell)
	_kill(wave.killed)
	cast.waves.append(wave)
	_run(groups)


## A card hits these cells itself. What it kills can light magic too.
func hit(cells: PackedInt32Array, force: int) -> void:
	var wave := Cast.Wave.new()
	for cell in cells:
		if body.hue[cell] == Body.HEART:
			_wound(cell, force, wave)
		else:
			wave.killed.append(cell)
	var ashes := _kill(wave.killed)
	cast.waves.append(wave)
	left = maxi(1, left - 1)
	_run(_light(ashes))


func _run(bursts: Array[Cast.Burst]) -> void:
	while bursts and left > 0:
		bursts = _next_wave(bursts)
		left -= 1
	cast.fallen = body.loose_after(_emptied)
	_empty(cast.fallen)
	_uproot()
	_collapse()
	for mark in marks.owned():
		mark.on_end(self)
	_uproot()


## Everything that these magics do at the same time. Returns the magics that they light.
func _next_wave(bursts: Array[Cast.Burst]) -> Array[Cast.Burst]:
	var wave := Cast.Wave.new()
	wave.bursts = bursts
	blows = {}
	var targets: Dictionary[int, bool] = {}
	var infected: Dictionary[int, bool] = {}
	for one in bursts:
		if one.is_fresh:
			_kill(Array(one.cells).filter(func(cell: int) -> bool: return body.hue[cell] != Body.HEART))
		_strike(one, targets, infected)
	for heart in blows:
		_wound(heart, blows[heart], wave)
	for cell in targets:
		if not body.is_empty(cell):
			wave.killed.append(cell)
	for mark in marks.owned():
		mark.on_killed(self, wave.killed)
	for one in bursts:
		cast.lessons[one.hue] += one.cells.size() + wave.killed.size() / float(bursts.size())
	var ashes := _kill(wave.killed)
	for cell in infected:
		if body.is_eye(cell):
			wave.turned.append(cell)
			body.hue[cell] = Magic.ROT
			body.sewn[cell] = 0
	cast.waves.append(wave)
	var next := _light(ashes)
	if wave.turned:
		next.push_front(Cast.Burst.new(Magic.ROT, wave.turned, true))
	for heart in wave.slain:
		if night.has_exploding_hearts():
			next.append(_explosion_of(heart))
	return next if next or left < 2 or wave.killed.is_empty() else _echo(wave.killed)


## Adds what one magic reaches. A heart is hit once in a wave, by the strongest magic that reaches it.
func _strike(one: Cast.Burst, targets: Dictionary[int, bool], infected: Dictionary[int, bool]) -> void:
	var magic := Magic.of(one.hue)
	var power := marks.power_of(one.hue)
	var force := 1 + power
	var reached := magic.reach(body, one.cells, power)
	for mark in marks.owned():
		force *= mark.force(one.hue)
		reached.append_array(mark.reach(body, one, power, reached))
	for cell in reached:
		if body.hue[cell] == Body.HEART:
			strike_heart(cell, force)
		elif not body.is_empty(cell):
			targets[cell] = true
	for cell in body.within(one.cells, 1):
		if body.hue[cell] == Body.HEART:
			strike_heart(cell, force)
		else:
			body.sewn[cell] = 0
	cast.relit += magic.kindles(one.cells.size(), power)
	for cell in magic.infects(body, one.cells.slice(0, ROT_SOURCES), power, 1 + marks.sum(Mark.Gift.SWARM)):
		infected[cell] = true
		for mark in marks.owned():
			for more in mark.reach_from_rot(body, cell):
				targets[more] = true
	for mark in marks.owned():
		mark.on_burst(self, one)


func strike_heart(heart: int, force: int) -> void:
	blows[heart] = maxi(force, blows.get(heart, 0))


func _wound(heart: int, force: int, wave: Cast.Wave) -> void:
	var hits := force
	if body.sewn[heart]:      # the cage takes the first hit
		body.sewn[heart] = 0
		force -= 1
	cast.wounds += force
	if force < body.life[heart]:
		body.life[heart] -= force
		wave.hurt.append(heart)
		wave.hits.append(hits)
		return
	_empty([heart])
	wave.slain.append(heart)
	cast.slain.append(heart)


## Empties these cells. Returns those that can light magic, by colour.
func _kill(cells: PackedInt32Array) -> Dictionary[int, PackedInt32Array]:
	var ashes: Dictionary[int, PackedInt32Array] = {}
	var burns_scars := marks.sum(Mark.Gift.SALT) > 0
	for cell in cells:
		var hue := body.hue[cell]
		if hue == Body.NONE:
			continue
		if hue == Body.SCAR and burns_scars:
			hue = Magic.FIRE
		if hue != Body.SCAR:
			if not ashes.has(hue):
				ashes[hue] = PackedInt32Array()
			ashes[hue].append(cell)
		cast.killed += 1
		body.hue[cell] = Body.NONE
		body.sewn[cell] = 0
		_emptied.append(cell)
	return ashes


func _empty(cells: PackedInt32Array) -> void:
	body.clear(cells)
	_emptied.append_array(cells)


## The colours that died often enough in this wave go off in the next one.
func _light(ashes: Dictionary[int, PackedInt32Array]) -> Array[Cast.Burst]:
	var lit: Array[Cast.Burst] = []
	for hue in Magic.NAMES.size():
		if ashes.has(hue) and ashes[hue].size() >= _kindling + cast.waves.size():
			var cells := ashes[hue]
			if cells.size() > _sources:
				cells.sort()
				cells = cells.slice(0, _sources)
			lit.append(Cast.Burst.new(hue, cells))
	return lit


## A dead chain starts again where it got highest, with the colour that is there most.
func _echo(killed: PackedInt32Array) -> Array[Cast.Burst]:
	if _echoes == 0:
		return []
	_echoes -= 1
	var top := killed[0]
	for cell in killed:
		top = mini(top, cell)
	var by_colour: Dictionary[int, PackedInt32Array] = {}
	for cell in body.within([top], 2):
		if body.is_eye(cell):
			by_colour.get_or_add(body.hue[cell], PackedInt32Array()).append(cell)
	var best := Magic.NONE as int
	for hue in Magic.NAMES.size():
		if by_colour.has(hue) and (best == Magic.NONE or by_colour[hue].size() > by_colour[best].size()):
			best = hue
	if best == Magic.NONE:
		return []
	_kill(by_colour[best])
	return [Cast.Burst.new(best, by_colour[best])]


## A heart that explodes takes the eyes around it, and burns.
func _explosion_of(heart: int) -> Cast.Burst:
	return Cast.Burst.new(Magic.FIRE, PackedInt32Array([heart]) + body.around(heart), true)


## Hearts with nothing around them have nothing to live on.
func _uproot() -> void:
	var lonely := body.lonely_hearts()
	_empty(lonely)
	cast.slain.append_array(lonely)


func _collapse() -> void:
	var share := COLLAPSE + maxi(0, night.throws - PATIENCE) * COLLAPSE_LATER
	if body.count() >= night.size_at_start * share:
		return
	var hearts := body.hearts()
	cast.slain.append_array(hearts)
	body.clear(hearts)
	for cell in body.hue.size():
		if not body.is_empty(cell):
			cast.fallen.append(cell)
	body.clear(cast.fallen)
	cast.has_collapsed = true


## Hits the lowest heart after the chain. What it held up falls.
func hurt_lowest_heart(force: int) -> void:
	var hearts := body.hearts()
	if hearts.is_empty():
		return
	var wave := Cast.Wave.new()
	_wound(hearts[-1], force, wave)
	cast.waves.append(wave)
	var more := body.loose_after(_emptied)
	_empty(more)
	cast.fallen.append_array(more)
