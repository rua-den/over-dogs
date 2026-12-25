extends SceneTree
## Source asset compatibility: exercise the real DogView body clock and native texture resources.
## No renderer changes or live Yard equipment/ownership claim.
const SpriteDb := preload("res://ui/sprite_db.gd")
const DogView := preload("res://ui/screens/dog_view.gd")
const PATH := "res://assets/gear/golden-retriever/run/"
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func clip_rect(body: Dictionary, row: int, col: int) -> Rect2:
	return Rect2(col * body.cell, row * body.cell, body.cell, body.cell)

func region(tex: Texture2D, rect: Rect2) -> AtlasTexture:
	var out := AtlasTexture.new()
	out.atlas = tex
	out.region = rect
	return out

func run() -> void:
	var meta: Dictionary = (load(PATH + "manifest.json") as JSON).data
	var body: Dictionary = SpriteDb.get_art("golden-retriever").run
	var view: Control = DogView.make("golden-retriever", 100.0)
	view.animate = false
	view.running = true
	root.add_child(view)
	ck(view._clip().texture == body.texture and body.texture.resource_path == meta.bodyFile, "actual native body source")
	ck(FileAccess.get_sha256(meta.bodyFile) == meta.bodySHA256, "body original exact bytes")
	ck(body.cell == 128 and meta.cell == body.cell and body.texture.get_size() == Vector2(512,512), "same run geometry")
	ck(body.rows == meta.directions and body.rows == ["down","left","right","up"], "native heading order")
	ck(body.pivot == Vector2(64,114) and Vector2(meta.pivot[0],meta.pivot[1]) == body.pivot and Vector2(meta.origin[0],meta.origin[1]) == Vector2.ZERO, "native pivot not HTML review-only pivot")
	ck(body.ms == [95,95,95,95] and Array(meta.legacyCatalogMs).map(func(v: Variant) -> int: return int(v)) == [84,77,84,77] and meta.frames.size() == 16, "native 380ms loop, not old catalog timing")
	ck(SpriteDb.get_art(view.art).down_scale == 1.0, "native down scale")
	ck(meta.paintOrder == DogView.SLOT_ORDER, "native item order")
	ck(meta.items.size() == 10 and not ResourceLoader.exists(PATH+"rain-coat.png") and not ResourceLoader.exists(PATH+"leather-vest.png"), "no un-authored coats")
	var pairs := 0
	var sample_clock := 0
	for row: int in range(4):
		view.facing = body.rows[row]
		for c: int in range(4):
			var mf: Dictionary = meta.frames[row*4+c]
			ck(mf.direction == body.rows[row] and mf.index == c and Rect2(mf.rect[0],mf.rect[1],mf.rect[2],mf.rect[3]) == clip_rect(body,row,c) and Vector2(mf.pivot[0],mf.pivot[1]) == body.pivot and mf.ms == body.ms[c], "registration "+str(row)+":"+str(c))
			view._ms = float(c)*95.0
			view.frame_offset = 0
			ck(view._frame_at(view._clip()) == c, "real DogView clock at frame onset")
			view._ms = (c+1.0)*95.0-0.01
			ck(view._frame_at(view._clip()) == c, "real DogView clock at frame end")
			view._ms = (c+1.0)*95.0
			ck(view._frame_at(view._clip()) == ((c+1)%4), "real DogView clock boundary")
			view.frame_offset = 1
			view._ms = float(c)*95.0
			ck(view._frame_at(view._clip()) == ((c+1)%4), "real DogView body phase offset")
			view.frame_offset = 0
			sample_clock += 4
	for item: String in meta.items:
		var info: Dictionary = meta.items[item]
		var path := PATH + String(info.file)
		ck(FileAccess.get_sha256(path) == info.sha256, item+" unchanged source file bytes")
		var tex: Texture2D = load(path)
		ck(tex != null and tex.get_size() == body.texture.get_size(), item+" imported texture")
		if tex == null:
			continue
		var image := tex.get_image()
		for row: int in range(4):
			view.facing = body.rows[row]
			for col: int in range(4):
				view._ms = col*95.0
				var body_col: int = view._frame_at(view._clip())
				var native_rect := clip_rect(body,row,body_col)
				var f: Dictionary = meta.frames[row*4+body_col]
				var layer_rect := Rect2(f.rect[0],f.rect[1],f.rect[2],f.rect[3])
				var base_atlas := region(body.texture,native_rect)
				var layer_atlas := region(tex,layer_rect)
				ck(base_atlas.region == layer_atlas.region, item+" shared source rectangle")
				# This is the common draw target prescribed by DogView's shipped _draw;
				# layer inherits body pivot, never the HTML gallery's 64,119.
				var scale_by: float = view.size.x / body.cell
				if row == 0:
					scale_by *= SpriteDb.get_art(view.art).down_scale
				var anchor := Vector2(view.size.x/2.0,view.size.y*0.96)
				var base_target := Rect2(anchor-body.pivot*scale_by,Vector2(body.cell,body.cell)*scale_by)
				var layer_target := Rect2(anchor-Vector2(f.pivot[0],f.pivot[1])*scale_by,Vector2(meta.cell,meta.cell)*scale_by)
				ck(base_target == layer_target and is_equal_approx(base_target.position.y,6.9375), item+" shared native draw origin")
				var crop := image.get_region(Rect2i(layer_rect))
				ck(crop.get_used_rect().has_area(), item+" nonempty actual native source region")
				pairs += 1
	view.free()
	ck(pairs==160 and sample_clock==64, "complete legacy four-pose coverage")
	print("%s Golden legacy Run asset import: %d checks, %d body/layer pose pairs, %d real body clock samples, %d failures (not Yard runtime)" % ["PASS" if failures==0 else "FAIL", checks,pairs,sample_clock,failures])
	quit(0 if failures==0 else 1)
