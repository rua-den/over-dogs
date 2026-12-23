extends SceneTree
## Produce native SpriteFrames banks without modifying/fusing the original transparent PNGs.
const FPS := 10.0

func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://native-wardrobe.json"))
	var cell := int(data.cell)
	for layer: String in data.sourceSHA256:
		var atlas := load("res://atlases/%s.png" % layer) as Texture2D
		if not atlas or atlas.get_size() != Vector2(2 * cell, 4 * cell):
			printerr("Invalid Texture2D atlas: ", layer)
			quit(1)
			return
		var bank := SpriteFrames.new()
		bank.remove_animation("default")
		for row: int in data.directions.size():
			var facing: String = data.directions[row]
			var action := StringName("idle_" + facing)
			bank.add_animation(action)
			bank.set_animation_speed(action, FPS)
			bank.set_animation_loop(action, true)
			for frame: int in int(data.frames):
				var part := AtlasTexture.new()
				part.atlas = atlas
				part.region = Rect2(frame * cell, row * cell, cell, cell)
				part.filter_clip = true
				bank.add_frame(action, part, float(data.durationMs[facing][frame]) * FPS / 1000.0)
		if ResourceSaver.save(bank, "res://frames/%s.tres" % layer) != OK:
			printerr("Could not save SpriteFrames: ", layer)
			quit(1)
			return
		print("Saved ", layer)
	quit(0)
