extends SceneTree

var names: Array = []
var play: Array[AnimatedSprite2D] = []
var frames_seen := {}
var phases := {}
var issues: Array[String] = []
var n_crops := 0
var sync_samples := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, msg: String) -> void:
	if not ok:
		issues.append(msg)

func verify() -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://contract.json"))
	var parent := Node2D.new()
	root.add_child(parent)
	var base := load("res://body.webp") as Texture2D
	var ids: Array = ["body"] + raw.items.keys()
	var body := base.get_image()
	for id in ids:
		var asset: Texture2D = base if id == "body" else load("res://" + raw.items[id].file)
		check(asset != null, "%s not imported" % id)
		if asset == null:
			continue
		var sheet := asset.get_image()
		check(sheet.get_size() == Vector2i(512,512) and sheet.detect_alpha() != Image.ALPHA_NONE,
			"%s wrong native atlas geometry or alpha" % id)
		var pack := SpriteFrames.new()
		pack.remove_animation("default")
		for row in range(4):
			var dir: String = raw.directions[row]
			var key := StringName("run_" + dir)
			pack.add_animation(key)
			pack.set_animation_speed(key,10.0)
			pack.set_animation_loop(key,true)
			for col in range(4):
				var f = raw.frames[row*4+col]
				var r := Rect2i(int(f.rect[0]),int(f.rect[1]),int(f.rect[2]),int(f.rect[3]))
				check(r == Rect2i(col*128,row*128,128,128) and f.direction == dir and f.index == col,
					"%s incorrect crop %s %s" % [id,dir,col])
				var cut := sheet.get_region(r)
				check(cut.get_used_rect().size.x > 2 and cut.detect_alpha() != Image.ALPHA_NONE,
					"%s empty/opaque cut %s %s" % [id,dir,col])
				if id != "body":
					var patch := body.get_region(r)
					patch.convert(Image.FORMAT_RGBA8)
					cut.convert(Image.FORMAT_RGBA8)
					var before := patch.get_data()
					patch.blend_rect(cut,Rect2i(0,0,128,128),Vector2i.ZERO)
					check(before != patch.get_data(), "%s body never changed %s %s" % [id,dir,col])
				var at := AtlasTexture.new()
				at.atlas = asset
				at.region = Rect2(r)
				at.filter_clip = true
				pack.add_frame(key,at,float(f.ms)/100.0)
				check(abs(pack.get_frame_duration(key,col)*1000.0/pack.get_animation_speed(key) - float(f.ms)) < 0.001,
					"%s timing differs %s %s" % [id,dir,col])
				n_crops+=1
			var actor := AnimatedSprite2D.new()
			actor.name = (id+"_"+dir).replace("-","_")
			actor.sprite_frames = pack
			actor.animation = key
			actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			actor.centered = false
			actor.offset = Vector2.ZERO # Manifest pivot null; same origin for body and gear.
			parent.add_child(actor)
			frames_seen[actor.name] = []
			phases[actor.name] = row
			actor.frame_changed.connect(on_frame.bind(actor))
			play.append(actor)
	for a in play:
		a.play()
	for tick in range(26):
		await process_frame
		for a in play:
			var at: int = phases[a.name]
			check(play[at].frame == a.frame, "%s not locked to body frame" % a.name)
		sync_samples+=1
	var loops := 0
	for a in play:
		var s: Array = frames_seen[a.name]
		check(s.size() >= 4 and s.slice(0,4) == [1,2,3,0], "%s wrong order %s" % [a.name,s])
		if s.size() >= 4 and s.slice(0,4) == [1,2,3,0]:
			loops += 1
	check(n_crops == 176 and loops == 44,"wrong native coverage")
	print(JSON.stringify({"compatible":issues.is_empty(),"godot":Engine.get_version_info().string,
		"nativeBodyAndLayerLoops":loops,"nativeCrops":n_crops,"exactCadenceFrames":raw.frameMs,
		"perDirectionSyncSamples":sync_samples,"issues":issues}))
	quit(0 if issues.is_empty() else 1)

func on_frame(a: AnimatedSprite2D) -> void:
	frames_seen[a.name].append(a.frame)
