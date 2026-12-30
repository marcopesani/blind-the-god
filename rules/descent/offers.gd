class_name Offers
extends RefCounted
## What the player can choose from in the descent: marks after a night, and doors before one.

## What a reward is made of. The name is what a door promises.
const KINDS: Dictionary[StringName, Array] = {
	&"magic": [Mark.Kind.EVOLUTION, Mark.Kind.FORM, Mark.Kind.SPELL],
	&"relic": [Mark.Kind.EVOLUTION, Mark.Kind.RELIC],
	&"tool": [Mark.Kind.TOOL],
}
## Marks from this many offers back come only when nothing else is left.
const FRESH := 6
## Fewer marks than this are no real choice.
const LEAST := 3
## Every this many nights, a mark that can grow can be taken once more.
const NIGHTS_FOR_MORE := 28
const DOORS := 2
const RELIC_CHANCE := 0.25
const RELIC_CHANCE_PER_FERVOR := 0.02
const TOOL_CHANCE := 0.25
const CURSED_RELIC_CHANCE := 0.55


## Up to [param count] different marks: first those of this kind, then others, but at most one relic among them.
## When too few are left for a real choice, owned marks that can grow fill it up.
static func marks(kind: StringName, count: int, night: int, owned: Marks, seen: Array, chance: Dice) -> Array[StringName]:
	var open := _open_marks(night, owned)
	var recent: Array = []
	for offer: Array in seen.slice(-FRESH):
		recent.append_array(offer)
	var others := KINDS.keys()
	chance.shuffle(others)
	others.erase(kind)
	var ranked: Array[Mark] = []
	for group: StringName in [kind] + others:
		var marks_of_group := open.filter(func(mark: Mark) -> bool: return mark.kind in KINDS[group])
		chance.shuffle(marks_of_group)
		for best: Mark.Kind in [Mark.Kind.EVOLUTION, Mark.Kind.FORM]:      # rare, so they come first
			ranked.append_array(marks_of_group.filter(func(mark: Mark) -> bool: return mark.kind == best))
		ranked.append_array(marks_of_group.filter(func(mark: Mark) -> bool: return mark.kind > Mark.Kind.FORM))
	var offered: Array[StringName] = []
	var relics := 0
	for is_old: bool in [false, true]:
		for mark in ranked:
			var is_extra_relic := kind != &"relic" and relics > 0 and mark.kind == Mark.Kind.RELIC
			if offered.size() < count and (mark.name in recent) == is_old and mark.name not in offered and not is_extra_relic:
				offered.append(mark.name)
				relics += int(mark.kind == Mark.Kind.RELIC)
	var stronger := owned.owned().filter(func(mark: Mark) -> bool: return mark.can_grow and mark.name not in offered)
	chance.shuffle(stronger)
	for mark: Mark in stronger.slice(0, maxi(0, LEAST - offered.size())):
		offered.append(mark.name)
	return offered


## The doors before a night, with the kind of reward behind each.
static func doors(night: int, fervor: int, owned: Marks, chance: Dice) -> Dictionary[StringName, StringName]:
	var has_relics := _open_marks(night, owned).any(func(mark: Mark) -> bool: return mark.kind in KINDS[&"relic"])
	var relic_chance := RELIC_CHANCE + RELIC_CHANCE_PER_FERVOR * mini(fervor, 10) if has_relics else 0.0
	var all := Chamber.DOORS.duplicate()
	chance.shuffle(all)
	var rewards: Dictionary[StringName, StringName] = {}
	for door: StringName in all.slice(0, DOORS):
		if door == &"cursed" and has_relics and chance.roll() < CURSED_RELIC_CHANCE or chance.roll() < relic_chance:
			rewards[door] = &"relic"
		else:
			rewards[door] = &"tool" if chance.roll() < TOOL_CHANCE else &"magic"
	return rewards


## The marks that the player can get now.
static func _open_marks(night: int, owned: Marks) -> Array[Mark]:
	var open: Array[Mark] = []
	for mark_name in Mark.all():
		var mark := Mark.named(mark_name)
		if mark.first_night <= night and _has_room(mark, night, owned):
			open.append(mark)
	return open


static func _has_room(mark: Mark, night: int, owned: Marks) -> bool:
	var level := owned.level_of(mark.name)
	if mark.kind == Mark.Kind.FORM:
		return owned.power_of(mark.magic) > 0 and not owned.form_of(mark.magic)
	@warning_ignore("integer_division")
	return level < (1 + night / NIGHTS_FOR_MORE if mark.can_grow else 1) \
			and mark.needs.keys().all(func(hue: int) -> bool: return owned.power_of(hue) >= mark.needs[hue])
