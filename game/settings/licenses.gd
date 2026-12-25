class_name Licenses
extends Control
## The licenses of what the game is made with, to read inside the game. The stores and the licenses ask for it.

signal closed

const FONTS: Array[String] = ["res://game/fonts/grenze_OFL.txt", "res://game/fonts/grenze_gotisch_OFL.txt"]


func _ready() -> void:
	for font in FONTS:
		_add(FileAccess.get_file_as_string(font))
	_add("This game uses Godot Engine, available under the following license:\n\n" + Engine.get_license_text())
	_add("Godot Engine contains these parts:")
	for component: Dictionary in Engine.get_copyright_info():
		_add(_describe(component))
	var texts := Engine.get_license_info()
	for license: String in texts:
		_add("%s\n\n%s" % [license, texts[license]])


static func _describe(component: Dictionary) -> String:
	var lines: PackedStringArray = [component.name]
	for part: Dictionary in component.parts:
		for owner_name: String in part.copyright:
			lines.append("© " + owner_name)
		lines.append("License: " + part.license)
	return "\n".join(lines)


## One label for each text: a single one with all of them is slow to lay out.
func _add(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", 34)
	%Texts.add_child(label)


func _on_back_pressed() -> void:
	closed.emit()
