extends SceneTree
var failures: Array[String] = []
var visited: Array[int] = []
var ticks: Array[int] = []
var current_tick := 0
var actor: AnimatedSprite2D
var frames: SpriteFrames
var manifest: Dictionary
func ck(ok: bool, msg: String) -> void:
	if not ok:
		failures.append(msg)
		push_error(msg)
func px_hash(im: Image) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(im.get_data())
	return h.finish().hex_encode()
func _initialize() -> void:
	call_deferred("test")
func observed() -> void:
	if actor.animation == &"east_run":
		visited.append(actor.frame)
		ticks.append(current_tick)
func setup() -> void:
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://manifest.json"))
	ck(manifest["pivot"] == [128.0,238.0], "canonical pivot")
	ck(FileAccess.get_sha256("res://compass-candidate-only.png") == manifest.compass_png_sha256,"compass byte hash")
	ck(FileAccess.get_sha256("res://east-run-candidate-only.png") == manifest.east_run_png_sha256,"east-run byte hash")
	var compass := Image.load_from_file("res://compass-candidate-only.png")
	var run := Image.load_from_file("res://east-run-candidate-only.png")
	var ct := ImageTexture.create_from_image(compass)
	var rt := ImageTexture.create_from_image(run)
	frames = SpriteFrames.new()
	frames.remove_animation(&"default")
	for i in 8:
		var d: String = manifest.order[i]
		var n := StringName("static_"+d)
		frames.add_animation(n)
		var r := Rect2i(i*256,0,256,256)
		var img := compass.get_region(r)
		ck(px_hash(img)==manifest.compass[d].rgba_sha256,"static exact "+d)
		var tex := AtlasTexture.new()
		tex.atlas = ct
		tex.region = Rect2(r)
		frames.add_frame(n,tex)
		ck(tex.get_size()==Vector2(256,256),"static dimensions "+d)
	frames.add_animation(&"east_run")
	frames.set_animation_speed(&"east_run",1000.0)
	frames.set_animation_loop(&"east_run",true)
	var sum_ms := 0
	var hash_seen := {}
	for i in 12:
		var r := Rect2i(i*256,0,256,256)
		var row: Dictionary = manifest.frames[i]
		var img := run.get_region(r)
		var sha := px_hash(img)
		ck(sha==row.rgba_sha256,"run exact "+str(i))
		hash_seen[sha]=true
		var tex := AtlasTexture.new()
		tex.atlas = rt
		tex.region = Rect2(r)
		frames.add_frame(&"east_run",tex,float(row.duration_ms))
		sum_ms += int(row.duration_ms)
		ck(tex.get_size()==Vector2(256,256),"run size "+str(i))
		ck(int(frames.get_frame_duration(&"east_run",i))==int(row.duration_ms),"timing")
	ck(hash_seen.size()==12 and sum_ms==400,"12 distinct and 400ms")
	actor = AnimatedSprite2D.new()
	actor.sprite_frames=frames
	actor.centered=false
	actor.offset=Vector2(-128,-238)
	actor.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(actor)
	actor.frame_changed.connect(observed)
func select(dir: String, action: String) -> StringName:
	# Deliberately diagnostic fallback, never fabricated directional run.
	var n := StringName("east_run" if dir=="E" and action=="run" else "static_"+dir)
	actor.play(n)
	return n
func test() -> void:
	setup()
	for d in manifest.order:
		ck(select(d,"idle")==StringName("static_"+d),"idle static "+d)
		ck(actor.sprite_frames.get_frame_count(actor.animation)==1,"static single image "+d)
		ck(actor.offset==Vector2(-128,-238),"pivot on switch")
		ck(select(d,"run")==(StringName("east_run") if d=="E" else StringName("static_"+d)),"explicit diagnostic run selection "+d)
	actor.stop()
	visited.clear()
	ticks.clear()
	select("E","run")
	actor.set_frame_and_progress(0,0.0)
	visited=[0]
	ticks=[0]
	for i in range(1,820):
		current_tick=i
		await process_frame
	ck(visited.size()>=25,"two complete wraps")
	for i in visited.size():
		ck(visited[i]==i%12,"frame visitation order "+str(i))
	if ticks.size()>24:
		ck(abs(ticks[12]-400)<=2 and abs(ticks[24]-800)<=2,"400ms loop boundaries")
	print("ACTUAL AnimatedSprite2D visited: ",visited," at fixed-fps=1000 process steps: ",ticks)
	ck(select("NW","run")==&"static_NW" and actor.frame==0,"NW explicit static fallback")
	await process_frame
	ck(select("E","idle")==&"static_E" and actor.frame==0,"E returns to its source idle")
	print("HEADLESS TECHNICAL: 8 static exact sources + 12 directional-run frames; failures=",failures.size())
	print("Framebuffer NOT_RUN (dummy renderer; prior local display setup denied AF_UNIX).")
	quit(0 if failures.is_empty() else 1)
