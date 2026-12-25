class_name Effects
extends Node2D
## Shows the effect with the name of each cue: the scene game/effects/<name>.tscn, with an [Effect] at its root.
## A cue without a scene shows nothing. Lives inside the [Stage].

const FOLDER := "res://game/effects/"
## How many blots and streaks stay on the wall, and pieces of flesh on the altar. The oldest leave first.
const MOST_REMAINS := 70
## How far the strongest shake moves the screen, and how much of its force is lost in a second.
const SHAKE_REACH := 21.0
const SHAKE_LOSS := 1.8

## No shakes, flashes, slow motion or blood on the glass. It starts with what the player asked the phone for.
static var calm := DisplayServer.accessibility_should_reduce_animation() == 1

## Loaded before the battle, so that the first use of an effect does not stop the game for a moment.
var _scenes: Dictionary[StringName, PackedScene] = {}
var _force := 0.0
var _time := 0.0

@onready var _wall: Node2D = $Wall
@onready var _altar: Node2D = $Altar
@onready var _front: Node2D = $Front
@onready var _glass: Glass = $Glass


func _ready() -> void:
	for file in ResourceLoader.list_directory(FOLDER):
		if file.get_extension() == "tscn":
			_scenes[file.get_basename()] = load(FOLDER + file)


func _process(delta: float) -> void:
	if not _force:
		return
	_time += delta
	_force = maxf(0, _force - delta * SHAKE_LOSS)
	get_viewport().canvas_transform.origin = Vector2(sin(_time * 71), cos(_time * 63)) * _force * SHAKE_REACH


func _exit_tree() -> void:
	get_viewport().canvas_transform.origin = Vector2.ZERO


func play(cue: Cue) -> void:
	if not _scenes.has(cue.name):
		return
	var effect: Effect = _scenes[cue.name].instantiate()
	_front.add_child(effect)
	effect.play(cue, self)


#region For the parts of an effect

func keep_on_wall(remains: Node2D) -> void:
	_keep(remains, _wall)


func keep_on_altar(remains: Node2D) -> void:
	_keep(remains, _altar)


## 1 is the strongest.
func shake(force: float) -> void:
	if not calm:
		_force = maxf(_force, force)


func flash(colour: Color, seconds: float) -> void:
	if not calm:
		_glass.flash(colour, seconds)


func smear() -> void:
	if not calm:
		_glass.smear()


static func _keep(remains: Node2D, place: Node2D) -> void:
	if remains.get_parent():
		remains.reparent(place)
	else:
		place.add_child(remains)
	if place.get_child_count() > MOST_REMAINS:
		var oldest := place.get_child(0)
		place.remove_child(oldest)
		oldest.queue_free()

#endregion
