extends GutTest

const WINDOW := Rect2i(0, 0, 540, 1200)


# Given a phone with a notch and a home bar,
# when the margins are computed,
# then they cover both, scaled from screen pixels to viewport units.
func test_notch_and_home_bar_are_scaled_to_viewport_units() -> void:
	var margins := SafeArea.margins(Rect2i(0, 60, 540, 1110), WINDOW, Vector2(1080, 2400))
	assert_eq(margins, {
		&"margin_left": 0, &"margin_top": 120, &"margin_right": 0, &"margin_bottom": 60,
	} as Dictionary[StringName, int])


# Given a desktop window that sits inside the usable part of the screen,
# when the margins are computed,
# then there are none.
func test_window_inside_safe_area_has_no_margins() -> void:
	var margins := SafeArea.margins(Rect2i(0, 30, 1920, 1050), Rect2i(400, 100, 450, 800), Vector2(1080, 1920))
	assert_eq(margins.values(), [0, 0, 0, 0] as Array[int])
