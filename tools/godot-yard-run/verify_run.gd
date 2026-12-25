extends SceneTree
# Audits exact source regions and native SpriteFrames. Never estimates source paw contact.
const FPS := 10.0
var issues: Array[String] = []
var clips := 0
var crops := 0
var cycles := 0
var preview := Node2D.new()
var actors: Array[AnimatedSprite2D] = []
var notes: Dictionary = {}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, issue: String) -> void:
	if not ok:
		issues.append(issue)

func build(entry: Dictionary, dirs: Array, row: int) -> void:
	var file := str(entry.resource)
	var ident := str(entry.id)
	var source := load(file) as Texture2D
	var count := int(entry.framesPerDirection)
	var cell := int(entry.cellPx)
	if source == null or source.get_size() != Vector2(count * cell, dirs.size() * cell):
		check(false, ident + " source could not load or wrong native dimensions")
		return
	var pixels := source.get_image()
	if pixels == null or not pixels.detect_alpha():
		check(false, ident + " source has no visible transparency")
		return
	var bank := SpriteFrames.new()
	bank.remove_animation("default")
	var polygons := {}
	var pack: Array = entry.frames
	for y in dirs.size():
		var dir := str(dirs[y])
		var action := StringName("run_" + dir)
		bank.add_animation(action)
		bank.set_animation_loop(action, true)
		bank.set_animation_speed(action, FPS)
		var unique := {}
		var elapsed := 0
		for x in count:
			var f: Dictionary = pack[y*count+x]
			var rect := Rect2i(int(f.rect[0]), int(f.rect[1]), int(f.rect[2]), int(f.rect[3]))
			var crop := pixels.get_region(rect)
			var coverage := crop.get_used_rect()
			check(coverage.size.x > 6 and coverage.size.y > 6, "%s %s/%d blank" % [ident,dir,x])
			var signature := HashingContext.new()
			signature.start(HashingContext.HASH_SHA256)
			signature.update(crop.get_data())
			var digest := signature.finish().hex_encode()
			check(not unique.has(digest), "%s %s/%d repeats a pose" % [ident,dir,x])
			unique[digest] = true
			var region := AtlasTexture.new()
			region.atlas = source
			region.region = Rect2(rect)
			region.filter_clip = true
			bank.add_frame(action,region,float(f.ms)*FPS/1000.0)
			elapsed += int(f.ms)
			crops += 1
		polygons[dir] = elapsed
		clips += 1
	var path := "res://sprites/%s-run.tres" % ident
	check(ResourceSaver.save(bank,path) == OK,ident + " failed to save SpriteFrames")
	var reopen := ResourceLoader.load(path,"SpriteFrames",ResourceLoader.CACHE_MODE_IGNORE) as SpriteFrames
	if reopen == null:
		check(false,ident + " failed to reopen SpriteFrames")
		return
	for y in dirs.size():
		var action := StringName("run_" + str(dirs[y]))
		check(reopen.get_frame_count(action) == count and reopen.get_animation_loop(action), str(action)+" loop mismatch")
		for index in count:
			var asset := reopen.get_frame_texture(action,index) as AtlasTexture
			check(asset != null and asset.filter_clip and asset.region == Rect2(index*cell,y*cell,cell,cell),
				"%s %s/%d changed region" % [ident,action,index])
			check(absf(reopen.get_frame_duration(action,index)*1000.0/FPS-float(pack[y*count+index].ms)) < 0.005,
				"%s %s/%d changed duration" % [ident,action,index])
	for y in dirs.size():
		var actor := AnimatedSprite2D.new()
		actor.name = (ident + "_" + str(dirs[y])).replace("-","_")
		actor.sprite_frames = reopen
		actor.animation = StringName("run_" + str(dirs[y]))
		actor.autoplay = actor.animation
		actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		actor.centered = false
		var pivot = pack[y*count].pivot
		# Legacy null pivots remain null in metadata; fallback only affects this review scene.
		actor.offset = -Vector2(pivot[0],pivot[1]) if pivot != null else -Vector2(cell/2.0,cell*.93)
		actor.position = Vector2(230 + y*116, 54 + row*52)
		actor.scale = Vector2.ONE * (44.0/cell) * float(entry.viewScale.get(dirs[y],1.0))
		actor.set_meta("run_ground_pivot_px",pivot)
		actor.set_meta("run_source_sha256",str(entry.sha256))
		preview.add_child(actor)
		actor.owner = preview
		actors.append(actor)
	notes[ident] = {"source":entry.source,"scope":entry.scope,"frameCount":count,
		"cycleMs":polygons,"sourcePivotsKnown":pack[0].pivot != null}
	var label := Label.new()
	label.position = Vector2(14, 35 + row*52)
	label.text = ident + (" (review)" if entry.scope=="review" else "")
	preview.add_child(label)
	label.owner = preview

func run() -> void:
	preview.name = "Over_Dogs_Yard_Run"
	root.add_child(preview)
	var m = JSON.parse_string(FileAccess.get_file_as_string("res://run_manifest.json"))
	for row in m.entries.size():
		build(m.entries[row], m.directions,row)
	var packed := PackedScene.new()
	check(packed.pack(preview)==OK and ResourceSaver.save(packed,"res://preview.tscn")==OK,"Output native preview not saved")
	var visited := {}
	var wrapped := {}
	for actor in actors:
		var name_key := actor.name
		visited[name_key] = {0:true}
		wrapped[name_key] = false
		var longest := actor.sprite_frames.get_frame_count(actor.animation)-1
		actor.frame_changed.connect(func():
			if actor.frame==0 and visited[name_key].has(longest):
				wrapped[name_key]=true
			visited[name_key][actor.frame]=true)
		actor.play()
	var longest_ms := 0
	for on_actor in notes.values():
		for cycle in on_actor.cycleMs.values():
			longest_ms = maxi(longest_ms, int(cycle))
	await create_timer(float(longest_ms)/1000.0 + .3).timeout
	for actor in actors:
		var survived: bool = wrapped[actor.name] and visited[actor.name].size()==actor.sprite_frames.get_frame_count(actor.animation)
		check(survived, str(actor.name)+" failed native full-cycle playback")
		if survived:
			cycles += 1
	var result := {"godot":Engine.get_version_info().string,"identities":notes.size(),"directionClips":clips,
		"distinctTransparentCrops":crops,"playedThroughLoop":cycles,"issues":issues,"assets":notes}
	var out := FileAccess.open("res://run-verdict.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(result,"  ")+"\n")
	out.close()
	for issue in issues:
		printerr(issue)
	quit(0 if issues.is_empty() else 1)
