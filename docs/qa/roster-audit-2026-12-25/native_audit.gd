extends SceneTree
## Test fixture ONLY. Pass isolated XDG_DATA_HOME. No production saves/game changes.
const MAIN := preload("res://ui/main.tscn")
const Db := preload("res://ui/sprite_db.gd")
const Battle := preload("res://ui/battle_screen.gd")
const CARDINAL := ["down","left","right","up"]
var checks := 0
var failures := 0
var app: Control
var today := "2026-12-01"
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",msg)
func frames(n: int = 6) -> void:
	for i: int in n: await process_frame
func loadout() -> void:
	for dog: Dictionary in app.player.state.dogs.values():
		dog.level = 60
		dog.star = 5
func claim_until(n: int) -> void:
	for i: int in range(app.player.state.claimed+1,n+1):
		var receipt: Dictionary = app.player.claim_stage(i)
		ck(receipt.ok,"normal sequential claim fixture stage "+str(i))
		if receipt.ok and receipt.reward.dog != "":
			print("ARRIVAL ",receipt.reward.dog," stage=",i)
		for id: String in app.player.unseen_stories(): app.player.see("story:"+id)
func run() -> void:
	root.size = Vector2i(360,640)
	app = MAIN.instantiate()
	app.today = func() -> String: return today
	app.save_directory = "user://roster_audit_%d" % OS.get_process_id()
	app.playtest_enabled = false
	app.bench_enabled = false
	root.add_child(app)
	await frames()
	# Default Vàng route; alternate starters use Player.arrival_id swap.
	app.player.set_dog_name("Vàng")
	ck(app.player.starter_id()=="vang","default starter")
	claim_until(20)
	for i: int in range(1,8):
		today = "2026-12-%02d" % i
		app.player.refresh_day()
	ck(app.player.state.dogs.has("may"),"daily 7-day recruit")
	print("ARRIVAL may day=",app.player.state.played)
	# Authored floor30 actual win on strong fixture (29-floor watermark preset;
	# not a claim that an owner played all 29 floors or used these levels).
	app.player.state.tower_cleared = 29
	loadout()
	app.open_tower(30)
	await frames()
	var b: Battle = app.battle
	b.finish_loading()
	b.set_process(false)
	b.start_button.pressed.emit()
	b.speed_buttons[4].pressed.emit()
	b.skip_intro()
	for i: int in 2800:
		if b.mode == Battle.Mode.RESULT: break
		b._process(0.25)
	ck(b.mode==Battle.Mode.RESULT and b.sim.outcome=="won" and app.player.state.dogs.has("tuyet"),"actual final tower encounter receipt recruits Tuyết")
	print("ARRIVAL tuyet floor=",app.player.state.tower_cleared," outcome=",b.sim.outcome," ticks=",b.sim.tick)
	app.go("home")
	await frames()
	claim_until(52)
	ck(app.player.state.dogs.size()==12,"12 actual acquired by normal grants in fixture, no injected dogs")
	app.go("home")
	await frames()
	ck(app.screen.dogs.size()==12,"native home instantiates all 12")
	var seen := {}
	for dog: Control in app.screen.dogs:
		dog.wander=false
		var id: String=dog.dog_id
		var spec: Dictionary=GameData.dog(id)
		var art: Dictionary=Db.get_art(spec.art)
		seen[id]=true
		ck(dog.view.art==spec.art,"actual YardDog identity "+id)
		ck(art.has("idle") and art.has("run") and art.has("bite")== (id=="milo"),"native actions "+id)
		for k: String in ["idle","run"]:
			dog.view.running=k=="run"
			var clip: Dictionary=art[k]
			var tex: Texture2D=clip.texture
			var c: int=clip.cell
			ck(tex!=null and tex.get_size()==Vector2(c*clip.ms.size(),c*4) and clip.rows==CARDINAL,"native atlas and four directions "+id+"/"+k)
			dog.view.animate=false
			dog.view.frame_offset=0
			var hashes := {}
			for j: int in 4:
				dog.view.facing=CARDINAL[j]
				var ms:=0.0
				for i: int in clip.ms.size():
					dog.view._ms=ms+0.1
					var plan: Dictionary=dog.view._draw_plan()
					ck(plan.body==tex and plan.region==Rect2(i*c,j*c,c,c),"actual YardDog draw plan "+id+"/"+k)
					var tile: Image=tex.get_image().get_region(Rect2i(plan.region))
					ck(tile.get_used_rect().has_area(),"native nonempty "+id+"/"+k)
					hashes[tile.get_data().hex_encode().sha256_text()]=true
					ms+=float(clip.ms[i])
			ck(hashes.size()==clip.ms.size()*4,"native distinct all pose regions "+id+"/"+k)
			# Failure to provide diagonal art MUST NOT count as 8dir.
			dog.view.facing="ne"
			dog.view._ms=0
			ck(dog.view._draw_plan().region.position.y==0 and not clip.rows.has("ne"),"unsupported diagonal falls back, not authored "+id+"/"+k)
		print("YARD ",id," art=",spec.art," idle=",art.idle.texture.resource_path," run=",art.run.texture.resource_path," bite=",art.has("bite"))
	ck(seen.size()==12,"12 distinct instantiated IDs")
	# Native Milo Bite asset; battle uses it for attack whereas others lack it.
	var bite: Dictionary=Db.get_art("milo").bite
	ck(bite.texture.get_size()==Vector2(1024,1024) and bite.rows==CARDINAL and bite.ms.size()==4,"native Milo Bite 4×4")
	var roster: Array=[]
	for d: Dictionary in GameData.dogs():
		var id: String=d.id
		roster.append(id)
		app.go("dogs")
		await frames()
		ck(app.screen.dog_buttons.has(id),"roster card "+id)
		app.screen.dog_buttons[id].pressed.emit()
		await frames()
		ck(app.screen_name=="dog" and app.screen.dog_id==id and app.screen.view.texture.resource_path=="res://assets/portraits/"+d.art+".webp","actual profile unique portrait "+id)
	# Select 5 actual owned dogs at a time, populate live battle setup via Main.
	var used:={}
	for group: int in 3:
		var team: Array=[]
		for i: int in 5: team.append(roster[(group*5+i)%roster.size()])
		ck(app.player.set_team(team).ok,"valid actual roster team")
		app.open_stage(1)
		await frames()
		b=app.battle
		b.finish_loading()
		for token: Control in b.board.tokens:
			if token.unit.is_foe: continue
			var id: String=token.unit.roster_id
			var art: String=GameData.dog(id).art
			ck(team.has(id) and token.unit.art==art and token.art.idle.texture==Db.get_art(art).idle.texture and token.art.run.texture==Db.get_art(art).run.texture,"native encounter token "+id)
			used[id]=true
			print("BATTLE ",id," texture=",token.art.idle.texture.resource_path)
		app.go("home")
		await frames()
	ck(used.size()==12,"12 real battle setup dog identities")
	# Content/source candidates: actual Godot decode, create ImageTexture and
	# SpriteFrames (NOT imported assets, not live and no timed playback claim).
	var source: String=ProjectSettings.globalize_path("res://").path_join("../art/source/run8-expansion-v1")
	var q: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source.path_join("catalog.json")))
	for entry: Array in q.new_art_queue:
		var id: String=entry[0]
		var resource := SpriteFrames.new()
		var poses:=0
		var hashes:={}
		for h: String in q.direction_order:
			var img:=Image.load_from_file(source.path_join(id+"/atlas/"+h+".png"))
			ck(img!=null and img.get_size()==Vector2i(1536,128),"Godot source decode "+id+"/"+h)
			var tex:=ImageTexture.create_from_image(img)
			resource.add_animation(h)
			for i: int in 12:
				var at:=AtlasTexture.new()
				at.atlas=tex
				at.region=Rect2(i*128,0,128,128)
				resource.add_frame(h,at)
				var crop:=img.get_region(Rect2i(at.region))
				ck(crop.get_used_rect().has_area(),"Godot source crop nonempty "+id+"/"+h)
				hashes[crop.get_data().hex_encode().sha256_text()]=true
				poses+=1
		ck(poses==96 and hashes.size()==96 and Db.get_art(id).is_empty(),"source candidate unique, no runtime mapping "+id)
		print("SOURCE ",id," 8×12 native decode/registration; NOT gameplay")
	app.free()
	await frames()
	print("%s native roster audit %d/%d" % ["PASS" if failures==0 else "FAIL",checks-failures,checks])
	quit(int(failures!=0))
