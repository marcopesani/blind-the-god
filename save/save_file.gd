class_name SaveFile
extends RefCounted
## One dictionary on the phone's storage. A write that is cut off, or a file that is damaged later,
## loses only the newest save: the one before it is still there.

const SEAL := 32

var _path: String


func _init(path: String) -> void:
	_path = path


func write(data: Dictionary) -> void:
	var bytes := var_to_bytes(data)
	var file := FileAccess.open(_path + ".new", FileAccess.WRITE)
	if not file:
		push_warning("Cannot save: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_buffer(_seal(bytes))
	file.store_buffer(bytes)
	file.flush()
	var error := file.get_error()
	file.close()
	if error:
		push_warning("Cannot save: %s" % error_string(error))
		return
	if FileAccess.file_exists(_path):
		DirAccess.rename_absolute(_path, _path + ".old")
	DirAccess.rename_absolute(_path + ".new", _path)


## The newest save that is whole, or an empty dictionary.
func read() -> Dictionary:
	for path: String in [_path, _path + ".new", _path + ".old"]:
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.size() > SEAL and _seal(bytes.slice(SEAL)) == bytes.slice(0, SEAL):
			return bytes_to_var(bytes.slice(SEAL))
	return {}


## Changes with any change of the bytes.
static func _seal(bytes: PackedByteArray) -> PackedByteArray:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish()
