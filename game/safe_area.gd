class_name SafeArea
extends MarginContainer
## Keeps its children clear of notches, rounded corners and system bars.


func _ready() -> void:
	get_viewport().size_changed.connect(_apply_margins)
	_apply_margins()


## Margins in viewport units. [param safe] and [param window] are in screen pixels.
static func margins(safe: Rect2i, window: Rect2i, viewport_size: Vector2) -> Dictionary[StringName, int]:
	var scale_factor := viewport_size / Vector2(window.size)
	var top_left := Vector2((safe.position - window.position).maxi(0)) * scale_factor
	var bottom_right := Vector2((window.end - safe.end).maxi(0)) * scale_factor
	return {
		&"margin_left": ceili(top_left.x),
		&"margin_top": ceili(top_left.y),
		&"margin_right": ceili(bottom_right.x),
		&"margin_bottom": ceili(bottom_right.y),
	}


func _apply_margins() -> void:
	var window := Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	# A minimized window or a display without a known safe area has nothing to avoid.
	if not window.has_area() or not safe.has_area():
		return
	var sides := margins(safe, window, get_viewport_rect().size)
	for side in sides:
		add_theme_constant_override(side, sides[side])
