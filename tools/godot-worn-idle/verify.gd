extends SceneTree
## Freeze each pose in the real AnimatedSprite2D and inspect the child textures actually drawn.
## A separately generated Pillow RGBA oracle checks those exact visible regions/order.
const Actor = preload("res://wardrobe.gd")
var issues: Array[String] = []
var counters := {"banks": 0, "native_regions": 0, "rgba_composites": 0,
	"facing_playbacks": 0, "excluded_contexts": 0, "missing_layer_fallback": 0, "preview_controls": 0}
var max_drift := 0


func _initialize() -> void:
	run.call_deferred()


func require(ok: bool, why: String) -> void:
	if not ok:
		issues.append(why)


func frame_pixels(tex: AtlasTexture) -> Image:
	var pixels := tex.atlas.get_image().get_region(Rect2i(tex.region))
	pixels.convert(Image.FORMAT_RGBA8)
	return pixels


func source_over(dst: Image, src: Image) -> Image:
	# The test models straight-alpha CanvasItem SRC_OVER. Godot Image.blend_rect
	# has different 8-bit edge rounding from CanvasItem/Pillow at very low alpha.
	var a := dst.get_data()
	var b := src.get_data()
	for i in range(0, a.size(), 4):
		var sa := b[i + 3]
		if sa == 0:
			continue
		var d := float(a[i + 3]) * (255.0 - sa) / 255.0
		var alpha := sa + d
		for c in 3:
			a[i + c] = roundi((b[i + c] * sa + a[i + c] * d) / alpha)
		a[i + 3] = roundi(alpha)
	return Image.create_from_data(128, 128, false, Image.FORMAT_RGBA8, a)


func check_composite(actual: Image, reference: Image, why: String) -> void:
	var expected := reference.get_data()
	var pixels := actual.get_data()
	if expected.size() != pixels.size():
		require(false, why + " different RGBA length")
		return
	var worst := 0
	for i in range(0, pixels.size(), 4):
		# Both compositors may discard RGB beneath alpha=0. Opaque/edge pixels must agree.
		var delta_a := absi(pixels[i+3] - expected[i+3])
		worst = maxi(worst, delta_a)
		if expected[i+3] > 0:
			for c in 3:
				worst = maxi(worst, absi(pixels[i+c] - expected[i+c]))
	max_drift = maxi(max_drift, worst)
	require(worst <= 3, "%s: RGBA drift %d exceeds 3/two 8-bit compositor roundings" % [why, worst])
	counters.rgba_composites += 1


func check_preview() -> void:
	var view := (load("res://preview.tscn") as PackedScene).instantiate()
	root.add_child(view)
	var step := view.find_child("StepPose", true, false) as Button
	var face := view.find_child("Facing", true, false) as OptionButton
	var paws := view.find_child("Gear_paws", true, false) as OptionButton
	if step == null or face == null or paws == null:
		require(false, "Preview controls not part of main scene")
	else:
		face.select(3)
		face.item_selected.emit(3)
		require(view.actor.facing == "up", "Preview facing did not bind to native actor")
		step.pressed.emit()
		require(view.actor.base_sprite.frame == 1 and not view.actor.base_sprite.is_playing(),
			"Preview step failed to pause/advance exact pose")
		paws.select(0)
		paws.item_selected.emit(0)
		require(view.actor.visible_item_ids().size() == 3 and "soft-paws" not in view.actor.visible_item_ids(),
			"Preview unequip did not update actual layers")
		paws.select(3)
		paws.item_selected.emit(3)
		require("runner-paws" in view.actor.visible_item_ids() and view.actor.base_sprite.frame == 1,
			"Preview outfit picker changed the pose rather than swapping the layer")
		counters.preview_controls += 4
	view.queue_free()


func run() -> void:
	var actor := Actor.new()
	root.add_child(actor)
	var data := actor.manifest
	var base := actor.base_sprite
	var case_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://verification/cases.json"))
	var atlases := actor.banks.duplicate()
	atlases["base"] = base.sprite_frames
	require(atlases.size() == 11, "Expected ten independent garment banks plus base")
	for id: String in atlases:
		var bank: SpriteFrames = atlases[id]
		require(bank.resource_path == "res://frames/%s.tres" % id, "Wrong serialized bank: " + id)
		require(FileAccess.get_sha256("res://atlases/%s.png" % id) == data.sourceSHA256[id], "Source PNG changed after export")
		for row: int in data.directions.size():
			var direction: String = data.directions[row]
			var action := StringName("idle_" + direction)
			require(bank.has_animation(action) and bank.get_animation_loop(action) and bank.get_frame_count(action) == 2,
				"Wrong animation format for %s:%s" % [id, direction])
			for pose: int in 2:
				var tex := bank.get_frame_texture(action, pose) as AtlasTexture
				if tex == null:
					require(false, "Missing AtlasTexture: " + id)
					continue
				require(tex.atlas.resource_path == "res://atlases/%s.png" % id and tex.filter_clip
					and tex.region == Rect2(pose * 128, row * 128, 128, 128), "Wrong resource/region " + id)
				var ms := bank.get_frame_duration(action, pose) * 1000.0 / bank.get_animation_speed(action)
				require(absf(ms - float(data.durationMs[direction][pose])) < 0.01, "Godot duration drift on " + id)
				counters.native_regions += 1
		counters.banks += 1
	require(base.offset == Vector2(-64, -119) and not base.centered, "Wrong base ground pivot")
	require(actor.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Nearest filtering lost")
	for row: int in data.directions.size():
		var direction: String = data.directions[row]
		actor.set_facing(direction)
		require(base.scale == Vector2.ONE * float(data.facingScale[direction]), "Facing scale mismatch")
		for case_id: String in case_data:
			var trial: Dictionary = case_data[case_id]
			var oracle := Image.new()
			var err := oracle.load_png_from_buffer(FileAccess.get_file_as_bytes("res://verification/%s.png" % case_id))
			if err != OK:
				require(false, "Missing RGBA oracle: " + case_id)
				continue
			oracle.convert(Image.FORMAT_RGBA8)
			actor.equip(trial.chosen)
			base.set_frame_and_progress(0, 0.0)
			for pose: int in 2:
				require(base.frame == pose and not base.is_playing(), "Manual step did not advance one true pose")
				require(actor.visible_item_ids() == trial.layers, "Wrong draw order in " + case_id)
				var pixels := frame_pixels(base.sprite_frames.get_frame_texture(base.animation, base.frame))
				var last_z := 0
				for slot: String in data.paintOrder:
					var layer: Sprite2D = actor.layers[slot]
					require(layer.offset == base.offset and not layer.centered and layer.position == Vector2.ZERO
						and layer.get_parent() == base and layer.z_index > last_z, "Layer geometry/order drift " + slot)
					last_z = layer.z_index
					if not layer.visible:
						require(layer.texture == null, "Hidden layer retains old frame")
						continue
					var tex := layer.texture as AtlasTexture
					require(tex.region == Rect2(pose * 128, row * 128, 128, 128), "Clothing did not follow live pose")
					var overlay := frame_pixels(tex)
					pixels = source_over(pixels, overlay)
				if case_id == "full-one":
					pixels.save_png("res://verification/native-%s-%d.png" % [direction, pose])
				check_composite(pixels, oracle.get_region(Rect2i(pose * 128, row * 128, 128, 128)),
					"%s:%s:%d" % [case_id, direction, pose])
				actor.step_pose()
			require(base.frame == 0, "Manual native poses did not wrap")
	for direction: String in data.directions:
		actor.equip(case_data["full-one"].chosen)
		actor.set_facing(direction)
		actor.set_playing(true)
		await create_timer(float(data.durationMs[direction][0]) / 1000.0 + 0.035).timeout
		require(base.frame == 1 and base.is_playing(), "Native clock did not reach authored frame 1 for " + direction)
		for slot: String in data.paintOrder:
			var layer: Sprite2D = actor.layers[slot]
			var tex := layer.texture as AtlasTexture
			require(layer.visible and tex and tex.region.position.x == 128, "Live layer lag on " + direction)
		actor.set_playing(false)
		counters.facing_playbacks += 1
	for ctx: Array in [["milo","idle",false], ["co-vang","idle",false], ["vang-battle","run",false],
		["vang-battle","idle",true], ["rat","idle",true], ["vang","idle",false]]:
		actor.set_context(ctx[0], ctx[1], ctx[2])
		actor.set_playing(true)
		require(not base.visible and not base.is_playing() and actor.visible_item_ids().is_empty(),
			"Unsigned scope rendered juvenile clothing: " + str(ctx))
		counters.excluded_contexts += 1
	actor.set_context("vang-battle", "idle")
	actor.banks.erase("red-collar")
	actor.equip(case_data["full-one"].chosen)
	require(base.visible and actor.visible_item_ids() == ["field-vest","soft-paws","cloth-band"],
		"A missing layer must not drop or replace Vàng or other garments")
	counters.missing_layer_fallback += 1
	actor.equip([])
	require(base.visible and actor.visible_item_ids().is_empty(), "Unequip left clothing on Vàng")
	check_preview()
	var report := {"godot": Engine.get_version_info().string, "checks": counters, "max_channel_drift": max_drift,
		"comparison": "Straight-alpha CPU composite from live Godot node AtlasTextures vs independent Pillow RGBA; not a GPU screenshot.",
		"source_manifest_sha256": data.sourceManifestSHA256, "issues": issues}
	var file := FileAccess.open("res://wardrobe-verdict.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  ") + "\n")
	file.close()
	for issue in issues:
		printerr(issue)
	print(JSON.stringify(report))
	quit(0 if issues.is_empty() else 1)
