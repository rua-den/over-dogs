extends SceneTree
# Independent atlas validation. Read the exact per-dog web asset bytes via Godot imports.
const CLOCK_FPS := 10.0
var failures: Array[String] = []
var frames_verified := 0
var clips_verified := 0
var sprites := 0
var played := 0
var preview := Node2D.new()
var animators: Array[AnimatedSprite2D] = []
var results: Array[Dictionary] = []

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, why: String) -> void:
	if not ok:
		failures.append(why)

func run() -> void:
	preview.name = "Battle_Idle_Import"
	root.add_child(preview)
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://import_manifest.json"))
	for dog_id in manifest.clips:
		inspect_dog(dog_id, manifest.clips[dog_id], manifest.directions)
	var scene := PackedScene.new()
	verify(scene.pack(preview) == OK, "Preview scene could not be packed")
	verify(ResourceSaver.save(scene, "res://preview.tscn") == OK, "Preview scene could not be saved")
	# Prove native animation engine advances each real SpriteFrames instance, not just that it reads.
	var events := {}
	for sprite in animators:
		events[sprite.name] = false
		sprite.frame_changed.connect(func(): events[sprite.name] = true)
	var native_wait := 0.0
	for item in manifest.clips.values():
		native_wait = maxf(native_wait, float(item.ms[0]) / 1000.0)
		for actual in item.get("facingMs", {}).values():
			native_wait = maxf(native_wait, float(actual[0]) / 1000.0)
	for direction in manifest.directions:
		for sprite in animators:
			sprite.stop()
			sprite.animation = StringName("idle_" + str(direction))
			face(sprite, str(direction))
			sprite.set_frame_and_progress(0, 0.0)
			events[sprite.name] = false
			sprite.play()
		await create_timer(native_wait + 0.25).timeout
		for name in events:
			verify(events[name], "%s failed native Idle playback: %s" % [name, direction])
			if events[name]:
				played += 1
	var result := {"godot": Engine.get_version_info().string, "dogs": sprites, "direction_clips": clips_verified,
		"frames": frames_verified, "native_playback_directions": played, "issues": failures, "imports": results}
	var report := FileAccess.open("res://godot-idle-verdict.json", FileAccess.WRITE)
	if report:
		report.store_string(JSON.stringify(result, "  ") + "\n")
		report.close()
	for failure in failures:
		printerr(failure)
	print(JSON.stringify(result))
	quit(0 if failures.is_empty() else 1)

func times_for(entry: Dictionary, direction: String) -> Array:
	return entry.get("facingMs", {}).get(direction, entry.ms)

func face(sprite: AnimatedSprite2D, direction: String) -> void:
	var factors: Dictionary = sprite.get_meta("facing_scale")
	var cell: int = sprite.get_meta("source_cell_px")
	sprite.scale = Vector2.ONE * (65.0 / cell) * float(factors.get(direction, 1.0))

func inspect_dog(dog_id: String, entry: Dictionary, dirs: Array) -> void:
	var source := load(entry.resource) as Texture2D
	if source == null:
		verify(false, dog_id + " not an imported Texture2D")
		return
	var cell := int(entry.cell)
	var count: int = entry.ms.size()
	var sheet := source.get_image()
	if source.get_width() != cell * count or source.get_height() != cell * dirs.size() or sheet == null:
		verify(false, dog_id + " unexpected atlas geometry")
		return
	var bank := SpriteFrames.new()
	bank.remove_animation("default")
	var alpha_sizes: Array[Vector2i] = []
	for y in range(dirs.size()):
		var anim := StringName("idle_" + str(dirs[y]))
		var unique := {}
		bank.add_animation(anim)
		bank.set_animation_speed(anim, CLOCK_FPS)
		bank.set_animation_loop(anim, true)
		for x in range(count):
			var expected := Rect2i(x * cell, y * cell, cell, cell)
			var crop := sheet.get_region(expected)
			var opaque := crop.get_used_rect()
			var real := opaque.size.x > 6 and opaque.size.y > 6 and not opaque.encloses(Rect2i(Vector2i.ZERO, Vector2i(cell, cell)))
			verify(real, "%s %s:%d is blank or not a transparent cutout" % [dog_id, anim, x])
			var hasher := HashingContext.new()
			hasher.start(HashingContext.HASH_SHA256)
			hasher.update(crop.get_data())
			var digest := hasher.finish().hex_encode()
			verify(not unique.has(digest), "%s %s duplicated pose %d" % [dog_id, anim, x])
			unique[digest] = true
			alpha_sizes.append(opaque.size)
			var frame := AtlasTexture.new()
			frame.atlas = source
			frame.region = Rect2(expected)
			frame.filter_clip = true
			bank.add_frame(anim, frame, float(times_for(entry, str(dirs[y]))[x]) * CLOCK_FPS / 1000.0)
			frames_verified += 1
		clips_verified += 1
	var dest := "res://sprites/%s-idle.tres" % dog_id
	verify(ResourceSaver.save(bank, dest) == OK, dog_id + " SpriteFrames save failed")
	var saved := ResourceLoader.load(dest, "SpriteFrames", ResourceLoader.CACHE_MODE_IGNORE) as SpriteFrames
	if saved == null:
		verify(false, dog_id + " SpriteFrames reopen failed")
		return
	for y in range(dirs.size()):
		var action := StringName("idle_" + str(dirs[y]))
		verify(saved.has_animation(action) and saved.get_animation_loop(action)
			and saved.get_frame_count(action) == count and saved.get_animation_speed(action) == CLOCK_FPS,
			dog_id + ": exported animation metadata does not match " + str(action))
		for x in range(count):
			var loaded := saved.get_frame_texture(action, x) as AtlasTexture
			verify(loaded != null and loaded.filter_clip and loaded.region == Rect2(x * cell, y * cell, cell, cell),
				dog_id + ": AtlasTexture region changed during native save/reopen")
			var ms := saved.get_frame_duration(action, x) * 1000.0 / CLOCK_FPS
			verify(absf(ms - float(times_for(entry, str(dirs[y]))[x])) < 0.01, dog_id + ": duration changed during native save/reopen")
	var actor := AnimatedSprite2D.new()
	actor.name = dog_id.replace("-", "_")
	actor.sprite_frames = saved
	var show_direction := "down" if dog_id == "milo" else "right"
	actor.animation = StringName("idle_" + show_direction)
	actor.autoplay = actor.animation
	actor.centered = false
	actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor.offset = -Vector2(float(entry.pivot[0]), float(entry.pivot[1]))
	actor.set_meta("source_cell_px", cell)
	actor.set_meta("facing_scale", entry.get("facingScale", {}))
	actor.set_meta("faction", entry.faction)
	face(actor, show_direction)
	actor.position = Vector2(70 + (sprites % 6) * 134, 135 + floorf(sprites / 6.0) * 155)
	actor.set_meta("idle_source_sha256", entry.sha256)
	actor.set_meta("ground_pivot_px", Vector2i(int(entry.pivot[0]), int(entry.pivot[1])))
	preview.add_child(actor)
	actor.owner = preview
	animators.append(actor)
	var label := Label.new()
	label.text = dog_id
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = actor.position + Vector2(-62, 6)
	label.size.x = 124
	preview.add_child(label)
	label.owner = preview
	results.append({"id": dog_id, "asset_sha256": entry.sha256, "source_atlas": entry.file,
		"frame_px": cell, "source_pivot_px": entry.pivot, "durations_ms": entry.ms, "poses_per_direction": count,
		"facing_scale": entry.get("facingScale", {}), "facing_ms": entry.get("facingMs", {}), "faction": entry.faction})
	sprites += 1
