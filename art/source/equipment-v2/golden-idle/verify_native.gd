extends SceneTree
var dirs = ["down","left","right","up"]
var ids = ["red-collar","reed-collar","tin-collar","cloth-band","blue-band","guard-band","soft-paws","leather-paws","runner-paws","field-vest"]
var actors: Array[AnimatedSprite2D] = []
var observed = {}
var expected := 4 * 11
var issues: Array[String] = []
func _initialize() -> void:
	run.call_deferred()
func check(cond: bool, msg: String) -> void:
	if not cond:
		issues.append(msg)
func run() -> void:
	var parent := Node2D.new()
	root.add_child(parent)
	var base := load("res://body.png") as Texture2D
	var keys = ["body"] + ids
	var layers = {}
	for id in keys:
		var source := (base if id == "body" else load("res://" + id + ".png")) as Texture2D
		check(source != null and source.get_width() == 512 and source.get_height() == 1024,id + " geometry")
		if source == null:
			continue
		var sheet := source.get_image()
		check(sheet.detect_alpha(),id + " alpha")
		layers[id] = sheet
		var bank := SpriteFrames.new()
		bank.remove_animation("default")
		for row in range(4):
			var anim := StringName("idle_" + dirs[row])
			bank.add_animation(anim)
			bank.set_animation_speed(anim,10.0)
			bank.set_animation_loop(anim,true)
			for col in range(2):
				var region := Rect2i(col * 256,row * 256,256,256)
				var crop := sheet.get_region(region)
				check(crop.get_used_rect().size.x > 4,id + " empty crop " + str(region))
				if id != "body":
					var dog := base.get_image().get_region(region)
					var orig := dog.get_data()
					dog.blend_rect(crop,Rect2i(0,0,256,256),Vector2i.ZERO)
					check(dog.get_data() != orig,id + " didn't alter fitted pixels")
				var frame := AtlasTexture.new()
				frame.atlas = source
				frame.region = Rect2(region)
				frame.filter_clip = true
				bank.add_frame(anim,frame,13.8 if col == 0 else 1.2)
				check(absf(bank.get_frame_duration(anim,col) * 1000.0 / bank.get_animation_speed(anim) - (1380.0 if col == 0 else 120.0)) < 0.001,id + " wrong frame timing")
			var actor := AnimatedSprite2D.new()
			actor.name = ("%s_%s" % [id,dirs[row]]).replace("-","_")
			actor.sprite_frames = bank
			actor.animation = anim
			actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			actor.centered = false
			actor.offset = Vector2(-128, -238)
			actor.position = Vector2(50 + row * 100,100)
			parent.add_child(actor)
			actors.append(actor)
			observed[actor.name] = []
			actor.frame_changed.connect(func(): observed[actor.name].append(actor.frame))
			actor.play()
	await create_timer(1.63).timeout
	var loops := 0
	for actor in actors:
		if observed[actor.name] == [1,0]:
			loops += 1
		else:
			issues.append("%s timing %s" % [actor.name,observed[actor.name]])
	check(loops == expected,"not all body/layer loops complete")
	print(JSON.stringify({"compatible":issues.is_empty(),"godot":Engine.get_version_info().string,"nativeBodyAndLayerLoops":loops,"exactCadenceFrames":[1380,120],"nativeCrops":expected*2,"issues":issues}))
	quit(0 if issues.is_empty() else 1)
