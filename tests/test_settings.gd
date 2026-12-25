extends GutTest

const PATH := "user://test_settings.save"

var _before := {}


func before_each() -> void:
	for ending in ["", ".new", ".old"]:
		if FileAccess.file_exists(PATH + ending):
			DirAccess.remove_absolute(PATH + ending)
	var settings := Settings.new(SaveFile.new(PATH))
	for field in Settings.SAVED:
		_before[field] = settings.get(field)


func after_each() -> void:
	var settings := Settings.new(SaveFile.new(PATH))
	for field in Settings.SAVED:
		settings.set(field, _before[field])


# Given a player who makes the music silent and the sounds quieter, and turns vibration, shakes and flashes off,
# when the panel is closed and the game starts again,
# then all of it is still so, where it works.
func test_changes_work_and_are_kept() -> void:
	var panel := _open_panel()
	panel.get_node("%Music").value = 0
	panel.get_node("%Sound").value = 0.4
	panel.get_node("%Vibration").button_pressed = false
	panel.get_node("%Shakes").button_pressed = false
	panel.get_node("%Done").pressed.emit()
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Music"), 1)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Sound"), 1)
	Rumble.is_on = true
	Effects.calm = false
	Settings.new(SaveFile.new(PATH))
	assert_eq(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Music")), 0.0)
	assert_almost_eq(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Sound")), 0.4, 0.001)
	assert_false(Rumble.is_on)
	assert_true(Effects.calm)


# Given a phone that asks for less motion, and no saved settings,
# when the panel opens,
# then shakes and flashes are off and the rest is on.
func test_first_settings_follow_the_phone() -> void:
	Effects.calm = true
	var panel := _open_panel()
	assert_eq(panel.get_node("%Shakes").text, "Off")
	assert_eq(panel.get_node("%Vibration").text, "On")
	assert_eq(panel.get_node("%Music").value, 1.0)


# Given the settings,
# when the player opens the licenses and goes back,
# then the texts of the fonts and of the engine are there, and the settings are open again.
func test_licenses_can_be_read_in_the_game() -> void:
	var panel := _open_panel()
	panel.get_node("%Licenses").pressed.emit()
	var licenses: Licenses = panel.get_child(-1)
	var texts := "\n".join(licenses.get_node("%Texts").get_children().map(func(label: Label) -> String: return label.text))
	for needed in ["The Grenze Project Authors", "The Grenze Gotisch Project Authors", Engine.get_license_text(), "FreeType"]:
		assert_string_contains(texts, needed)
	licenses.get_node("%Back").pressed.emit()
	await wait_process_frames(2)
	assert_false(is_instance_valid(licenses))


# Given a font license in a text file, which an export leaves out by itself,
# when the game is exported for any store,
# then the file goes with it.
func test_exports_contain_the_font_licenses() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for preset in ["preset.0", "preset.1", "preset.2"]:
		var filter: String = presets.get_value(preset, "include_filter")
		for font in Licenses.FONTS:
			assert_true(font.trim_prefix("res://").match(filter), "%s in %s" % [font, preset])


func _open_panel() -> SettingsPanel:
	var panel: SettingsPanel = load("res://game/settings/settings_panel.tscn").instantiate()
	panel.settings = Settings.new(SaveFile.new(PATH))
	return add_child_autofree(panel)
