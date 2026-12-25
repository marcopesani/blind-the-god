class_name Settings
extends RefCounted
## What the player can change. Each setting lives in the place where it works, and this only keeps it in a file.

const SAVED: Array[StringName] = [&"music", &"sound", &"vibration", &"calm"]

## From 0 to 1.
var music: float:
	get: return _volume(&"Music")
	set(value): _set_volume(&"Music", value)
## From 0 to 1.
var sound: float:
	get: return _volume(&"Sound")
	set(value): _set_volume(&"Sound", value)
var vibration: bool:
	get: return Rumble.is_on
	set(value): Rumble.is_on = value
## No shakes and flashes.
var calm: bool:
	get: return Effects.calm
	set(value): Effects.calm = value

var _file: SaveFile


## Puts the saved settings to work. One that was never saved stays as it is.
func _init(file: SaveFile) -> void:
	_file = file
	var data := file.read()
	for field in SAVED:
		set(field, data.get(field, get(field)))


func save() -> void:
	var data := {}
	for field in SAVED:
		data[field] = get(field)
	_file.write(data)


static func _volume(bus: StringName) -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))


static func _set_volume(bus: StringName, volume: float) -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), volume)
