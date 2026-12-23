extends SceneTree

const DIRECTIONS := ["down", "left", "right", "up"]
const CELL := 128
const MS := [84, 77, 84, 77]
const PIVOT := Vector2(64,119)
var actors: Array[AnimatedSprite2D] = []
var observed := {}
var issues: Array[String] = []
var count := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, hint: String) -> void:
	if not ok:
		issues.append(hint)

func run() -> void:
	var container := Node2D.new()
	root.add_child(container)
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://manifest.json"))
	check(meta.identity == "golden-retriever" and meta.ownerId == "golden" and meta.pivot == null and meta.frames == 4, "manifest identity/frames")
	var ids: Array = ["body"] + meta.items.keys()
	var body := ResourceLoader.load("res://body.webp") as Texture2D
	check(body != null and body.get_size() == Vector2(512, 512), "body geometry")
	if body == null:
		quit(1)
		return
	var visible := body.get_image()
	for id in ids:
		var tex := (body if id == "body" else ResourceLoader.load("res://" + str(meta.items[id].file))) as Texture2D
		check(tex != null and tex.get_size() == body.get_size(), "atlas geometry " + str(id))
		if tex == null:
			continue
		var img := tex.get_image()
		check(img.detect_alpha(), "atlas alpha " + str(id))
		var resource := SpriteFrames.new()
		resource.remove_animation("default")
		for r in range(4):
			var anim := StringName("run_" + DIRECTIONS[r])
			resource.add_animation(anim)
			resource.set_animation_speed(anim, 10.0)
			resource.set_animation_loop(anim, true)
			for f in range(4):
				var rect := Rect2i(f * CELL, r * CELL, CELL, CELL)
				var frame := img.get_region(rect)
				check(frame.get_used_rect().size.x > 5 and frame.get_used_rect().size.y > 3, "empty frame " + str(id) + str(rect))
				if id != "body":
					var nude := visible.get_region(rect)
					var before := nude.get_data()
					nude.blend_rect(frame, Rect2i(0, 0, CELL, CELL), Vector2i.ZERO)
					check(nude.get_data() != before, "no visible fitted pixels " + str(id) + str(rect))
				var region := AtlasTexture.new()
				region.atlas = tex
				region.region = Rect2(rect)
				region.filter_clip = true
				resource.add_frame(anim, region, float(MS[f]) / 100.0)
				count += 1
				check(absf(resource.get_frame_duration(anim,f) * 1000 / resource.get_animation_speed(anim) - MS[f]) < 0.001, "frame timing")
			var actor := AnimatedSprite2D.new()
			actor.name = ("%s_%s" % [id,DIRECTIONS[r]]).replace("-","_")
			actor.sprite_frames = resource
			actor.animation = anim
			actor.centered = false
			actor.offset = -PIVOT
			actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			container.add_child(actor)
			actors.append(actor)
			observed[actor.name] = []
			actor.frame_changed.connect(func(): observed[actor.name].append(actor.frame))
			actor.play()
	await create_timer(0.37).timeout
	var loops := 0
	for actor in actors:
		if observed[actor.name] == [1, 2, 3, 0]:
			loops += 1
		else:
			issues.append("%s timing %s" % [actor.name, observed[actor.name]])
	check(loops == 44 and count == 176, "incomplete native loop or missing crop")
	print(JSON.stringify({"compatible":issues.is_empty(),"nativeMs":MS,"godot":Engine.get_version_info().string,
		"nativeCrops":count,"nativeBodyAndLayerLoops":loops,"issues":issues}))
	quit(0 if issues.is_empty() else 1)
