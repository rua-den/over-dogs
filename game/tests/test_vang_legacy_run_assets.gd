extends SceneTree
## Native import proof for existing authored 4x4 Run art. Not a live Yard renderer test.
const SpriteDb = preload("res://ui/sprite_db.gd")
const PATH := "res://assets/gear/vang-battle/run/"
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func region_for(frame: int, facing: int, tex: Texture2D) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas=tex
	a.region=Rect2(frame*128,facing*128,128,128)
	return a

func run() -> void:
	var meta: Dictionary = (load(PATH+"manifest.json") as JSON).data
	var body: Dictionary = SpriteDb.get_art("vang-battle").run
	ck(meta.bodyFile==body.texture.resource_path,"native canonical Vàng texture")
	ck(FileAccess.get_sha256(meta.bodyFile)==meta.bodySHA256,"same body bytes")
	ck(FileAccess.get_sha256(meta.frameDefinitions)==meta.frameDefinitionsSHA256,"same frame definitions bytes")
	ck(meta.cell==body.cell and body.cell==128 and body.texture.get_size()==Vector2(512,512),"same cell and atlas")
	ck(body.rows==meta.directions and body.rows==["down","left","right","up"],"same row order")
	ck(body.pivot==Vector2(64,119) and Vector2(meta.pivot[0],meta.pivot[1])==Vector2(64,119) and Vector2(meta.origin[0],meta.origin[1])==Vector2.ZERO,"same pivot and origin")
	ck(body.ms.map(func(v: Variant) -> int: return int(v))==[90,95,80,95] and meta.frames.size()==16,"exact native body timing")
	ck(meta.items.size()==10 and not ResourceLoader.exists(PATH+"rain-coat.png") and not ResourceLoader.exists(PATH+"leather-vest.png"),"un-authored coats not manufactured")
	for row: int in 4:
		for col: int in 4:
			var mf: Dictionary = meta.frames[row*4+col]
			ck(mf.direction==body.rows[row] and mf.index==col and Array(mf.rect).map(func(v: Variant) -> int: return int(v))==[col*128,row*128,128,128] and mf.pivot==meta.pivot and float(mf.ms)==float(body.ms[col]),"metadata "+str(row)+":"+str(col))
	var body_tex: Texture2D = body.texture
	var pair_count := 0
	var native_animations := 0
	for item: String in meta.items:
		var info: Dictionary = meta.items[item]
		var path: String = PATH+String(info.file)
		ck(FileAccess.get_sha256(path)==info.sha256,item+" exact authored file")
		var t: Texture2D = load(path)
		ck(t!=null and t.get_size()==body_tex.get_size(),item+" imported texture")
		if t==null:
			continue
		var pixels := t.get_image()
		ck(pixels!=null and not pixels.is_empty(),item+" decoded native texture")
		if pixels==null or pixels.is_empty():
			continue
		var body_sprite := AnimatedSprite2D.new()
		var layer_sprite := AnimatedSprite2D.new()
		body_sprite.sprite_frames=SpriteFrames.new()
		layer_sprite.sprite_frames=SpriteFrames.new()
		root.add_child(body_sprite)
		body_sprite.add_child(layer_sprite)
		body_sprite.centered=false
		layer_sprite.centered=false
		body_sprite.offset=-body.pivot
		layer_sprite.offset=Vector2.ZERO
		layer_sprite.position=-body.pivot
		for row: int in 4:
			var anim_name: String = body.rows[row]
			for streams: Array in [[body_sprite.sprite_frames,body_tex],[layer_sprite.sprite_frames,t]]:
				var f: SpriteFrames=streams[0]
				f.add_animation(anim_name)
				f.set_animation_speed(anim_name,10.0)
				f.set_animation_loop(anim_name,true)
				for col: int in 4:
					f.add_frame(anim_name,region_for(col,row,streams[1]),float(body.ms[col])/100.0)
			body_sprite.play(anim_name)
			layer_sprite.play(anim_name)
			body_sprite.pause()
			layer_sprite.pause()
			for col: int in 4:
				body_sprite.set_frame_and_progress(col,0.0)
				layer_sprite.set_frame_and_progress(col,0.0)
				var a: AtlasTexture=body_sprite.sprite_frames.get_frame_texture(anim_name,col)
				var b: AtlasTexture=layer_sprite.sprite_frames.get_frame_texture(anim_name,col)
				ck(a.region==b.region and a.region==Rect2(col*128,row*128,128,128) and a.atlas==body_tex and b.atlas==t,item+" same native frame "+anim_name+str(col))
				ck(is_equal_approx(body_sprite.sprite_frames.get_frame_duration(anim_name,col),layer_sprite.sprite_frames.get_frame_duration(anim_name,col)),item+" same body frame time "+anim_name+str(col))
				ck(body_sprite.frame==layer_sprite.frame and body_sprite.offset==layer_sprite.position,item+" same drawn origin")
				var crop:=pixels.get_region(Rect2i(col*128,row*128,128,128))
				ck(crop.get_used_rect().has_area(),item+" non-empty alpha cell")
				pair_count+=1
			native_animations+=1
		body_sprite.free()
	ck(pair_count==160 and native_animations==40,"all item/pose import pairs")
	print("%s Vang legacy Run native assets: %d checks, %d synchronized pose indices, %d four-frame clips, %d failures (import proof; not Yard runtime)" % ["PASS" if failures==0 else "FAIL",checks,pair_count,native_animations,failures])
	quit(0 if failures==0 else 1)
