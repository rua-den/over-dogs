extends SceneTree
## Pure diagnostics. Vàng source is read only from repository art/source, packed
## in memory and installed in a temporary private cache; no registry/save/export.
const Oct := preload("res://ui/octant_clip.gd")
const Db := preload("res://ui/sprite_db.gd")
const View := preload("res://ui/screens/dog_view.gd")
const MAIN := preload("res://ui/main.tscn")
const SOURCE_CODES := ["n","ne","e","se","s","sw","w","nw"]
const LEGACY_ROWS := ["down","left","right","up"]
var checks := 0
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)
func frames(n: int = 6) -> void:
	for i: int in n: await process_frame
func spec(action: String, columns: int, cell: int = 128) -> Dictionary:
	var times: Array = []
	for i: int in columns: times.append(30)
	var scales := {}
	for face: String in Oct.ROWS: scales[face] = 1.0
	var m := {"rows": Oct.ROWS.duplicate(), "cell_px": cell, "pivot": [int(cell * 0.5), cell - 9],
		"frame_ms": times, "loop": action in Oct.LOOPED, "direction_scale": scales}
	if action in ["bite","mark"]: m["contact_frame"] = 2
	return m
func diagnostic() -> Dictionary:
	var base := ProjectSettings.globalize_path("res://").path_join("../art/source/vang-run8-v1")
	var grid := Image.create_empty(1536,1024,false,Image.FORMAT_RGBA8)
	grid.fill(Color.TRANSPARENT)
	var metadata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("manifest.json")))
	for i: int in SOURCE_CODES.size():
		var h: String = SOURCE_CODES[i]
		var strip := Image.load_from_file(base.path_join(String(metadata.directions[h].atlas)))
		ck(strip != null and strip.get_size() == Vector2i(1536,128), "diagnostic original strip "+h)
		if strip == null: return {}
		strip.convert(Image.FORMAT_RGBA8)
		grid.blit_rect(strip, Rect2i(0,0,1536,128), Vector2i(0,i*128))
	var tex := ImageTexture.create_from_image(grid)
	var m := spec("run",12)
	# SOURCE WIP fixture only, read exact pivot and timings and validate structure.
	m.pivot = metadata.directions.n.pivot
	m.frame_ms = metadata.directions.n.frames.map(func(x: Dictionary) -> float: return float(x.duration_ms))
	var clip := Oct.validate_clip("run",m,tex)
	ck(not clip.is_empty(), "WIP source clip registered for test only")
	if clip.is_empty(): return {}
	var hashes := {}
	for row: int in 8:
		for col: int in 12:
			var f := grid.get_region(Rect2i(col*128,row*128,128,128))
			ck(f.get_used_rect().has_area(), "nonempty native diagnostic pose")
			var ctx := HashingContext.new()
			ctx.start(HashingContext.HASH_SHA256)
			ctx.update(f.get_data())
			var digest := ctx.finish().hex_encode()
			ck(digest == metadata.directions[SOURCE_CODES[row]].frames[col].sha256_rgba, "exact authored source crop "+SOURCE_CODES[row]+":"+str(col))
			hashes[digest]=true
	ck(hashes.size()==96,"96 distinct authored crops — not mirrored cardinal substitutions")
	for invalid: String in ["rows","pivot","ms","cell","scale","loop"]:
		var bad := m.duplicate(true)
		match invalid:
			"rows": bad.rows[1]=bad.rows[0]
			"pivot": bad.pivot[1]=128
			"ms": bad.frame_ms[3]=0
			"cell": bad.cell_px=256
			"scale": bad.direction_scale.erase("up")
			"loop": bad.loop=false
		ck(Oct.validate_clip("run",bad,tex).is_empty(),"reject invalid "+invalid)
	return clip
func shape_family() -> Dictionary:
	# Transparent synthetic textures solely to test schema/dimension guards,
	# NOT art candidates and never rendered as dogs or entered in normal registry.
	var specs := {}
	var textures := {}
	for action: String in Oct.REQUIRED:
		var n := 12 if action=="run" else (2 if action=="idle" else 4)
		specs[action] = spec(action, n)
		textures[action] = ImageTexture.create_from_image(Image.create_empty(128*n,1024,false,Image.FORMAT_RGBA8))
	var m := {"schema":1,"art":"schema-fixture","gear_policy":"legacy_when_worn","clips":specs}
	var pack := Oct.validate_pack("schema-fixture",m,textures)
	ck(pack.size()==5,"complete structural family accepted (not artistic approval)")
	ck(Oct.validate_pack("wrong-id",m,textures).is_empty(),"reject mismatched identity")
	var missing := m.duplicate(true)
	missing.clips.erase("walk")
	ck(Oct.validate_pack("schema-fixture",missing,textures).is_empty(),"reject partial family")
	var policy := m.duplicate(true)
	policy.gear_policy="guess_gear"
	ck(Oct.validate_pack("schema-fixture",policy,textures).is_empty(),"reject unsafe gear policy")
	var bad := m.duplicate(true)
	bad.clips.bite.contact_frame=0
	ck(Oct.validate_pack("schema-fixture",bad,textures).is_empty(),"reject invalid authored contact marker")
	ck(Oct.phase_frame(pack.bite,0.50,0.50)==2 and Oct.phase_frame(pack.bite,0.49,0.50)<2 and Oct.phase_frame(pack.bite,1.0,0.5)==3,"weighted visual strike reaches authored contact at scheduled beat")
	ck(Oct.phase_frame(pack.bite,0.45,0.45)==2 and Oct.phase_frame(pack.mark,0.8,0.8)==2,"heel/mark visual phases align independently")
	return pack
func run() -> void:
	ck(Db.OCTANT_MANIFESTS.is_empty(),"no production opt-in (Milo art not approved)")
	# Direction contract: axes/diagonals, clockwise tie, hysteresis at boundaries,
	# zero input retains bearing. Screen +Y points down; not a game grid action.
	for i: int in 8:
		var face: String=Oct.ANGLES[i]
		ck(Oct.choose(Vector2.from_angle(deg_to_rad(i*45.0)),"")==face,"octant center "+face)
	ck(Oct.choose(Vector2.from_angle(deg_to_rad(22.5)),"")=="down_right","half-angle deterministic clockwise tie")
	ck(Oct.choose(Vector2.ZERO,"up_left")=="up_left","zero movement stable")
	ck(Oct.choose(Vector2.from_angle(deg_to_rad(25.0)),"right")=="right","hold boundary from right")
	ck(Oct.choose(Vector2.from_angle(deg_to_rad(30.0)),"right")=="down_right","turn after hysteresis")
	ck(Oct.choose(Vector2.from_angle(deg_to_rad(20.0)),"down_right")=="down_right","reverse boundary stable")
	ck(Oct.choose(Vector2.from_angle(deg_to_rad(16.0)),"down_right")=="right","return after hysteresis")
	var family := shape_family()
	# Exact default 4-way body parity on all shipped IDs: compare actual draw
	# plan source rect, target coordinates, texture and frame selection to prior rule.
	Db._cache.clear()
	ck(Db.files("milo").all(func(p: String) -> bool: return not p.contains("octant")) and Db._cache.is_empty(),"preload list no source/mass octant entries")
	for dog: Dictionary in GameData.dogs():
		var legacy: Dictionary=Db.get_art(dog.art)
		var v: Control=View.make(dog.art,100.0)
		v.animate=false
		v.frame_offset=0
		root.add_child(v)
		for action: String in ["idle","run"]:
			v.running=action=="run"
			var c: Dictionary=legacy[action]
			ck(c.rows==LEGACY_ROWS and not Oct.enabled(c),"unchanged default four-way "+dog.id+"/"+action)
			for i: int in 4:
				v.facing=LEGACY_ROWS[i]
				var ms:=0.0
				for j: int in c.ms.size():
					v._ms=ms+0.1
					var plan: Dictionary=v._draw_plan()
					var scale: float=100.0/c.cell*(float(legacy.down_scale) if i==0 else 1.0)
					var expected:=Rect2(Vector2(50,96)-c.pivot*scale,Vector2(c.cell,c.cell)*scale)
					ck(plan.body==c.texture and plan.region==Rect2(j*c.cell,i*c.cell,c.cell,c.cell) and plan.target.is_equal_approx(expected),"legacy exact source/pivot "+dog.id+"/"+action)
					ms+=float(c.ms[j])
		v.face_movement(Vector2(1,-1))
		ck(v.facing=="up","legacy Yard tie remains vertical "+dog.id)
		v.free()
	var clip := diagnostic()
	if clip.is_empty():
		quit(1)
		return
	var old: Dictionary=Db.get_art("vang-battle")
	var fixture:=old.duplicate()
	fixture["legacy"]=old
	fixture["run"]=clip
	# Test-only cache injection: incomplete Run8 candidate is deliberately NOT
	# accepted by validate_pack and cannot be discovered by production registry.
	Db._cache["vang-battle"]=fixture
	var app: Control=MAIN.instantiate()
	app.save_directory="user://octant_fixture_%d" % OS.get_process_id()
	app.playtest_enabled=false
	app.bench_enabled=false
	root.add_child(app)
	await frames()
	app.player.set_dog_name("Vàng")
	app.go("home")
	await frames()
	var dog: Control=app.screen.dogs[0]
	ck(dog.dog_id=="vang","actual Vàng yard instance in disposable profile")
	dog.wander=false
	var view: Control=dog.view
	view.animate=false
	view.frame_offset=0
	for i: int in 8:
		var face: String=Oct.ROWS[i]
		var angle: float=deg_to_rad(-90.0+i*45.0)
		dog.run_toward(dog.position+Vector2.from_angle(angle)*50)
		ck(view.facing==face and view.running,"real YardDog heading "+face)
		for j: int in 12:
			view._ms=j*30.0+0.1
			var plan: Dictionary=view._draw_plan()
			ck(plan.body==clip.texture and plan.region==Rect2(j*128,i*128,128,128),"actual YardDog diagnostic atlas cell "+face+":"+str(j))
			ck((plan.target.position+clip.pivot*(view.size.x/128.0)).is_equal_approx(Vector2(view.size.x/2.0,view.size.y*0.96)),"same ground anchor "+face)
		dog._stand()
		ck(not view.running and view.facing==face and view._draw_plan().body==old.idle.texture,"stop preserves bearing; unfitted legacy Idle, no fake diagonal")
	# Physical update through the real YardDog process. No RNG or animation-clock
	# changes to the normal loop: manually step the disposable fixture.
	dog.place(Rect2(0,0,360,640),Vector2(100,220))
	dog._target=dog.position+Vector2(30,-30)
	dog._wait=0
	dog.run_toward(dog._target)
	dog.wander=true
	dog.set_process(false)
	var initial: Vector2=dog.position
	dog._process(0.25)
	ck(dog.position.x>initial.x and dog.position.y<initial.y and view.facing=="up_right","real YardDog moves diagonally toward target")
	for i: int in 12:
		dog._process(0.25)
		if not view.running: break
	ck(not view.running and view._draw_plan().body==old.idle.texture,"real process reaches target and stops")
	# Registered Vàng 4-way gear must stay matched even while candidate bare Run8
	# is in the cache. Never paint the old 512×512 overlay over 1536×1024 body.
	dog.wander=false
	view.setup("vang-battle",{"collar":{"item":"red-collar","tier":1}})
	dog.run_toward(dog.position+Vector2(20,-20))
	var worn: Dictionary=view._draw_plan()
	ck(not view.has_octant("run") and worn.body==old.run.texture and worn.layers.size()==1 and worn.layers[0].resource_path.ends_with("/run/red-collar.png"),"gear worn: matched entire legacy run package")
	view.setup("vang-battle",{})
	dog.run_toward(dog.position+Vector2(20,-20))
	ck(view.has_octant("run") and view._draw_plan().body==clip.texture and view._draw_plan().layers.is_empty(),"gear removed: diagnostic octant bare body returns")
	app.open_stage(1)
	await frames()
	app.battle.finish_loading()
	var token: Control=app.battle.board.tokens[0]
	ck(token.unit.roster_id=="vang","real battle token")
	token.move_to(token.position+Vector2(32,-32),260.0,"walk")
	ck(token.direction=="right" and token._octant_direction=="up_right","battle cardinal sign unchanged, separate bearing")
	var plan: Dictionary=token._sprite_plan(Vector2(20,40),1.0,0.0)
	ck(plan.texture==clip.texture and plan.facing=="up_right" and plan.source.position.y==128,"real UnitToken selects true NE row only for diagnostic")
	token.force_direction("left")
	ck(token._sprite_plan(Vector2(20,40),1.0,0.0).facing=="left","forced existing cue takes priority")
	# Isolate structural action selection without substituting any fake art in
	# game/export. Test renderer selection and contact phase only (no draw).
	var art: Dictionary=token.art
	var structural:=art.duplicate()
	structural.merge(family,true)
	token.art=structural
	token._move={}
	token.act("heel",640.0,Vector2(1,-1))
	token._act.t=640.0*0.45
	plan=token._sprite_plan(Vector2(20,40),1.0,0.0)
	ck(plan.action=="bite" and plan.facing=="up_right" and plan.source.position.x==256,"authored bite uses native heel contact time and bearing")
	token.act("lunge",320.0,Vector2(-1,1),0.0,"mark",0.8)
	token._act.t=320.0*0.8
	plan=token._sprite_plan(Vector2(20,40),1.0,0.0)
	ck(plan.action=="mark" and plan.facing=="down_left" and plan.source.position.x==256,"explicit Mark track follows scheduled visual beat")
	token.art=art
	Db._cache["vang-battle"]=old
	app.free()
	await frames()
	ck(Db.OCTANT_MANIFESTS.is_empty() and Db.get_art("vang-battle").run==old.run,"no lasting fixture mapping")
	print("%s octant contract: %d/%d (source diagnostic only, production registry EMPTY)" % ["PASS" if failures==0 else "FAIL",checks-failures,checks])
	quit(int(failures!=0))
