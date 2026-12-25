extends GutTest

## The stores refuse a longer text. Apple counts the keywords in bytes, all others count characters.
const LIMITS: Dictionary[String, int] = {
	"name": 30,
	"app_store_subtitle": 30,
	"app_store_promotional_text": 170,
	"google_play_short_description": 80,
	"description": 4000,
}


# Given the limits of both stores,
# when a store text is edited,
# then it still fits.
func test_store_texts_fit_their_limits() -> void:
	for field in LIMITS:
		assert_between(_text(field).length(), 1, LIMITS[field], field)
	assert_between(_text("app_store_keywords").to_utf8_buffer().size(), 1, 100, "app_store_keywords")


func _text(field: String) -> String:
	return FileAccess.get_file_as_string("res://store/listing/%s.txt" % field).strip_edges()
