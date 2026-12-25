extends RefCounted
## The Photo screen's device-local PNG strips. Only enumerate on explicit request.
const DIR := "user://photos"
const SIZE := Vector2i(336, 504)
const MAX_BYTES := 2 * 1024 * 1024

static func allowed(name: String) -> bool:
	# Original names and same-second captures with a numeric suffix.
	var rx := RegEx.create_from_string("^dan-[0-9]{4}-[0-9]{2}-[0-9]{2}-[0-9]{6}(-[0-9]{3,})?\\.png$")
	return name == name.get_file() and name.strip_edges() == name and rx.search(name) != null

static func names(directory: String = DIR) -> PackedStringArray:
	var result: Array[String] = []
	var dir := DirAccess.open(ProjectSettings.globalize_path(directory))
	if dir != null:
		for name: String in dir.get_files():
			if allowed(name) and not dir.is_link(name):
				result.append(name)
	result.sort_custom(_newer)
	return PackedStringArray(result)

static func _newer(a: String, b: String) -> bool:
	if a.left(21) != b.left(21):
		return a.left(21) > b.left(21)
	return a.get_basename().substr(22).to_int() > b.get_basename().substr(22).to_int()

static func read(name: String, directory: String = DIR) -> Dictionary:
	if not allowed(name):
		return {}
	var dir := DirAccess.open(ProjectSettings.globalize_path(directory))
	if dir == null or dir.is_link(name):
		return {}
	var file := FileAccess.open(directory.path_join(name), FileAccess.READ)
	if file == null or file.get_length() < 33 or file.get_length() > MAX_BYTES:
		return {}
	# Reject outside sizes before asking the PNG decoder to allocate.
	file.big_endian = true
	if file.get_32() != 0x89504e47 or file.get_32() != 0x0d0a1a0a:
		return {}
	if file.get_32() != 13 or file.get_32() != 0x49484452:
		return {}
	if file.get_32() != SIZE.x or file.get_32() != SIZE.y:
		return {}
	file.seek(0)
	var bytes := file.get_buffer(file.get_length())
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK or img.get_size() != SIZE:
		return {}
	return {"bytes": bytes, "image": img}

static func save(strip: Image, directory: String = DIR) -> String:
	if strip == null or strip.get_size() != SIZE or DirAccess.make_dir_recursive_absolute(directory) != OK:
		return ""
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")
	var stem := "dan-%s" % stamp
	var name := stem + ".png"
	var serial := 1
	# Never overwrite another capture during a quick double shot.
	while FileAccess.file_exists(directory.path_join(name)):
		name = "%s-%03d.png" % [stem, serial]
		serial += 1
	var path := directory.path_join(name)
	return path if strip.save_png(path) == OK else ""

static func caption(name: String) -> String:
	if not allowed(name):
		return ""
	var date := name.substr(4, 10)
	var time := "%s:%s:%s" % [name.substr(15, 2), name.substr(17, 2), name.substr(19, 2)]
	var serial := name.get_basename().substr(21)
	return "%s  %s%s" % [date, time, serial]
