extends SceneTree

var issues: Array[String] = []
var ui_images: int = 0
var dog_images: int = 0
var dog_ids: Dictionary = {}

func _initialize() -> void:
	var args = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass dog root paths as res://... after --")
		quit(2)
		return
	for path in args:
		scan(path, true, "")
	scan("res://overdogs_ui", false, "")
	var skin = load("res://overdogs_ui/od-ui_v001.tres")
	if not skin is Theme:
		issues.push_back("UI Theme could not be loaded")
	if dog_images == 0 or ui_images == 0:
		issues.push_back("No dog or no UI textures")
	for e in issues:
		printerr(e)
	print(JSON.stringify({"godot": Engine.get_version_info().string, "dog_textures": dog_images, "ui_textures": ui_images, "dog_dirs": dog_ids.size(), "issues": issues.size()}))
	quit(0 if issues.is_empty() else 1)

func scan(path: String, dog: bool, breed: String) -> void:
	var dir = DirAccess.open(path)
	if dir == null:
		issues.push_back("Missing directory: " + path)
		return
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			scan(path.path_join(sub), dog, sub if breed.is_empty() else breed)
	for file in dir.get_files():
		if not (file.ends_with(".png") or file.ends_with(".svg")):
			continue
		var resource = load(path.path_join(file))
		if not resource is Texture2D or resource.get_width() <= 0 or resource.get_height() <= 0:
			issues.push_back("Texture failed: " + path.path_join(file))
		elif dog:
			dog_images += 1
			dog_ids[breed] = true
		else:
			ui_images += 1
