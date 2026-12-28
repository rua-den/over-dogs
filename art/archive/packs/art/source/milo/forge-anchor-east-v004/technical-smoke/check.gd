extends SceneTree
# Technical clock only; candidate must be independently reviewed.
const PIVOT := Vector2(128,238)
var bad := 0
var step := 0
var visits: Array[Vector2i] = []
func check(ok: bool, message: String) -> void:
	if not ok:
		bad += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("test")
func sha(im: Image) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(im.get_data())
	return h.finish().hex_encode()
func test() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(2)
		return
	var source_path := args[0]
	if FileAccess.get_sha256(source_path) != "22defb5a60603b496adc946fc3161bd1c66e47969f82485ac91534f8ba6ba47d":
		push_error("Original run atlas hash mismatch")
		quit(2)
		return
	var source := Image.load_from_file(source_path)
	source.convert(Image.FORMAT_RGBA8)
	var durations: Array = [100,100,100,100]
	var slots: Array = [{"source":0},{"source":1},{"source":2},{"source":3}]
	var candidate: Image
	if args.size() >= 2:
		var cfg = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
		if not cfg is Dictionary:
			quit(2)
			return
		if cfg.get("schema","") != "milo-e-anchored-study-v1" or cfg.get("pivot",[]) != [128.0,238.0] or cfg.get("cycle_ms",0) != 400:
			push_error("Unexpected manifest schema, pivot or period")
			quit(2)
			return
		var atlas_dir := args[1].get_base_dir()
		candidate = Image.load_from_file(atlas_dir.path_join("atlas.png"))
		durations = []
		slots = []
		var elapsed := 0
		for row in cfg.get("frames",[]):
			var idx := slots.size()
			check(int(row.index)==idx and int(row.start_ms)==elapsed and row.rect == [256.0*idx,0.0,256.0,256.0], "row index/time/rect")
			if row.kind == "anchor":
				check(elapsed == int(row.anchor_index)*100,"authored anchor time")
				slots.append({"source":int(row.anchor_index),"atlas_index":idx,"rgba_sha256":str(row.pixel_sha256)})
			else:
				check(row.kind == "inbetween","explicit inbetween")
				slots.append({"new":idx,"rgba_sha256":str(row.pixel_sha256)})
			durations.append(row.duration_ms)
			elapsed += int(row.duration_ms)
		if not candidate or candidate.get_height() != 256 or candidate.get_width() % 256 != 0:
			push_error("Expected candidate atlas with 256 square cells in one row")
			quit(2)
			return
		candidate.convert(Image.FORMAT_RGBA8)
	if slots.size() != durations.size() or slots.size() < 4 or slots.size() > 8:
		quit(2)
		return
	var canon_hashes: Array[String] = []
	for i in 4:
		canon_hashes.append(sha(source.get_region(Rect2i(256*i,512,256,256))))
	var fps := SpriteFrames.new()
	fps.add_animation(&"e")
	fps.set_animation_speed(&"e",1000.0)
	fps.set_animation_loop(&"e",true)
	var seen: Dictionary = {}
	var total := 0
	var anchors := 0
	for i in slots.size():
		var frame: Image
		var slot: Dictionary = slots[i]
		if slot.has("source"):
			if slot.source != anchors or anchors >= 4:
				push_error("Canonical source slots must remain in order 0–3")
				quit(2)
				return
			frame = source.get_region(Rect2i(256*anchors,512,256,256))
			anchors += 1
		else:
			var k := int(slot.get("new",-1))
			if not candidate or k < 0 or k * 256 >= candidate.get_width():
				quit(2)
				return
			frame = candidate.get_region(Rect2i(k*256,0,256,256))
		var digest := sha(frame)
		var bbox := frame.get_used_rect()
		var duration := int(durations[i])
		check(duration > 0 and durations[i] == duration,"positive integral duration")
		check(not seen.has(digest),"distinct exact RGBA")
		if slot.has("atlas_index"):
			check(digest==slot.rgba_sha256 and digest==sha(candidate.get_region(Rect2i(256*int(slot.atlas_index),0,256,256))),"exact canonical anchor in output atlas")
		if slot.has("new"):
			check(not canon_hashes.has(digest),"new frame not exact copy of canonical")
			check(digest == slot.get("rgba_sha256",""),"candidate hash expectation")
		check(bbox.size.x > 0 and bbox.size.y > 0 and bbox.position.x > 0 and bbox.position.y > 0 and bbox.end.x < 256 and bbox.end.y < 256,"nonblank, not clipped")
		seen[digest] = true
		total += duration
		fps.add_frame(&"e",ImageTexture.create_from_image(frame),float(duration))
		print("slot=%d, ms=%d, bbox=%s, sha=%s" % [i,duration,str(bbox),digest])
	check(anchors==4 and total==400,"canonical anchors and 400ms period")
	var actor := AnimatedSprite2D.new()
	actor.sprite_frames = fps
	actor.centered = false
	actor.offset = -PIVOT
	actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(actor)
	actor.play(&"e")
	visits.append(Vector2i(0,0))
	actor.frame_changed.connect(func(): visits.append(Vector2i(actor.frame,step)))
	for i in range(1, 820):
		step = i
		await process_frame
	check(visits.size() == slots.size()*2+1,"two exact loops")
	if visits.size() == slots.size()*2+1:
		var expected_ms := 0
		for i in visits.size():
			var expected_i := i%slots.size()
			check(visits[i].x==expected_i and abs(visits[i].y-expected_ms)<=2,"frame/transition clock")
			expected_ms+=int(durations[expected_i])
	if args.size() >= 3 and DisplayServer.get_name() != "headless":
		actor.hide()
		for j in [32,48,64]:
			var row_y := 55.0 + (float(j)-32.0)*4.0
			for i in slots.size():
				var still := Sprite2D.new()
				still.texture=fps.get_frame_texture(&"e",i)
				still.centered=false
				still.position=Vector2(16+i*72,row_y)
				still.scale=Vector2.ONE*(float(j)/256.0)
				still.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
				root.add_child(still)
		await RenderingServer.frame_post_draw
		var capture := root.get_texture().get_image()
		check(capture.save_png(args[2])==OK,"framebuffer screenshot saved")
		print("Godot framebuffer ", capture.get_size(), " at ",DisplayServer.get_name())
	else:
		print("Framebuffer NOT_RUN")
	print("Godot sprite %s, failures=%d; mobile/runtime/art NOT_RUN" % [visits,bad])
	quit(0 if bad==0 else 1)
