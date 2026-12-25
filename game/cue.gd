class_name Cue
extends RefCounted
## One thing that just happened on a screen, for everything that shows or plays it.
## docs/architecture.md lists the names.

var name: StringName
## Where it happened, in the units of the screen. A burst has more cells after the first point.
var points: PackedVector2Array
## What it reached, in the order that it got there.
var targets: PackedVector2Array
## How much of it there was. For one eye of a burst: its place in the order, from 0.
var strength: float
var colour: Color
## Words that jump out there.
var text := ""


func _init(cue_name: StringName, at: PackedVector2Array = [], how_much := 1.0, tint := Color.WHITE,
		reached: PackedVector2Array = []) -> void:
	name = cue_name
	points = at
	strength = how_much
	colour = tint
	targets = reached
