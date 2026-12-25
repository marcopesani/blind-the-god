extends GutTest

var _presets := ConfigFile.new()


func before_all() -> void:
	assert_eq(_presets.load("res://export_presets.cfg"), OK)


# Given the APK for test phones and the bundle for Google Play,
# when either is exported,
# then both are the same app to Android.
func test_android_presets_share_one_package_name() -> void:
	assert_eq(_option("Android", "package/unique_name"), _option("Google Play", "package/unique_name"))


# Given a public repository,
# when the presets are saved,
# then they hold no signing secret.
func test_presets_hold_no_signing_secrets() -> void:
	var filled_in: Array[String] = []
	for section in _presets.get_sections():
		for key in _presets.get_section_keys(section):
			var is_secret := key.begins_with("keystore/") or key.contains("provisioning_profile")
			if is_secret and _presets.get_value(section, key) != "":
				filled_in.append("%s in [%s]" % [key, section])
	assert_eq(filled_in, [] as Array[String])


func _option(preset: String, key: String) -> Variant:
	for section in _presets.get_sections():
		if _presets.get_value(section, "name", "") == preset:
			return _presets.get_value(section + ".options", key)
	fail_test("No preset named %s" % preset)
	return null
