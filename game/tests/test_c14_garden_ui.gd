extends SceneTree
## Actual Godot main scenes; saved M78 fixture plus real wins M79–86. No Godot Web or phone claims.
const Pacing := preload("res://tools/balance/pacing.gd")
const Main := preload("res://ui/main.tscn")
const Lamps := preload("res://ui/paired_lamps.gd")
var out := OS.get_environment("OVERDOGS_C14_EVIDENCE")
var tag := ""
var app: Control
var checks := 0
var failed := 0
var captures := 0
var seen := {}
var resets_seen := 0

func _initialize() -> void: run.call_deferred()

func ck(ok: bool, what: String) -> void:
	checks += 1
	if not ok: failed += 1; printerr("FAIL GARDEN UI ",tag," ",what)

func anim(frames := 5) -> void:
	for i in frames: await process_frame

func photo(name_: String) -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless": return
	if seen.has(tag+name_): return
	seen[tag+name_] = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	ck(img != null and img.get_size()==root.size,"framebuffer pixel dimensions")
	if img != null:
		ck(img.save_png(out.path_join(tag+"-"+name_+".png"))==OK,"save frame "+name_)
		captures += 1

func tap(where: Vector2) -> void:
	ck(root.get_visible_rect().has_point(where),"pointer in viewport")
	for pressed: bool in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT; e.position=where; e.pressed=pressed
		root.push_input(e,true)
	await anim()

func press(b: Button) -> void:
	var rect := b.get_global_rect()
	ck(b.is_visible_in_tree() and root.get_visible_rect().grow(1).encloses(rect),"entire button "+b.name+" "+str(rect))
	var px:=rect.size*root.get_final_transform().get_scale().abs()
	ck(px.x>=43.99 and px.y>=43.99,"44px "+b.name)
	await tap(rect.get_center())

func tile(n: int) -> void:
	var board: Control = app.battle.board
	ck(board.cell_px*root.get_final_transform().get_scale().x>=43.99,"44px cells")
	await tap(board.get_global_transform()*board.centre(n))

func stage_win(b: Control,n: int) -> void:
	# Under --fixed-fps 60 the actual scene receives one normal presentation frame
	# at a time: no step_sim, flush, skip_intro, board.advance or forced result.
	var photographed:=false
	var gust_seen:=false
	var previous:int=b.sim.paired_ticks
	var last_tick:int=b.sim.tick
	var frames:=0
	ck(b.speed==1,"normal 1x battle speed")
	while b.mode!=b.Mode.RESULT and frames<18000:
		await process_frame
		frames+=1
		if b.mode==b.Mode.FIGHT and n==85 and not gust_seen:
			for token in b.board.tokens:
				if token.shown_hp>0 and token.shown_gust_index>=0:
					ck(not b.board.danger_cells().is_empty(),"actual displayed enemy gust, warning cells present")
					await photo("M85-live")
					gust_seen=true
					break
		if last_tick==b.sim.tick: continue
		last_tick=b.sim.tick
		if previous>0 and b.sim.paired_ticks==0 and b.sim.outcome.is_empty():
			resets_seen+=1
			ck(not b._lamp_reset_text.is_empty() and b._text_label.text==b._lamp_reset_text,"actual reset cause rendered, without inventing one")
			await photo("M%d-interruption"%n)
		previous=b.sim.paired_ticks
		if n!=84:
			ck(int(b._lamp_bar.value)==b.sim.paired_ticks,"meter equals sim tick")
			if not photographed and b.sim.paired_ticks>=6 and b.sim.paired_ticks<20:
				await photo("M%d-charge"%n)
				photographed=true
	if n==85: ck(gust_seen,"wind actually appeared in live 1x gameplay")
	ck(b.mode==b.Mode.RESULT,"uninterrupted scene reached its result")
	await anim(8)
	ck(b.result_panel!=null,"result mounted M"+str(n))
	if b.result_panel and n!=84:
		ck(b.result_panel.reason_label.text==Lamps.result_line(b.sim.result(),b.sim),"actual reason and elapsed")
		ck(b.result_panel.reason_label.get_visible_line_count()==b.result_panel.reason_label.get_line_count(),"localized result fits")
	if b.result_panel: await photo("M%d-%s-result"%[n,b.sim.outcome])

func fixture(lang:String,dims:Vector2i) -> bool:
	root.size=dims; tag=lang+"-"+str(dims.x)
	var s:="user://c14-design-%s-%s-%s"%[tag,OS.get_process_id(),Time.get_ticks_usec()]
	OdLocale.preference_path=s+".cfg"; OdLocale.change(lang)
	app=Main.instantiate();app.save_directory=s;app.playtest_enabled=false;app.bench_enabled=false
	app.today=func()->String:return "2026-12-27"
	root.add_child(app);await anim()
	# Old-only reference roster and normal progression spend (no fabricated build).
	# Preparation claims the first 77 receipts; then the engine must actually win 78–82.
	app.player.adopt("vang"); app.player.claim_daily()
	var ids:=["vang","muc","milo","bap","lap"]
	for n:int in range(1,78):
		if n==61: app.player.see("epilogue:vet-sang-sau-gieng-co")
		var avail:Array=[]
		for id:String in ids:
			if app.player.state.dogs.has(id): avail.append(id)
		for id:String in app.player.state.team:
			if avail.size()<mini(5,app.player.state.dogs.size()) and id not in avail: avail.append(id)
		app.player.set_team(avail); Pacing.spend(app.player,{})
		ck(app.player.claim_stage(n).ok,"setup receipt M"+str(n))
	Pacing.spend(app.player,{})
	for n:int in range(78,83):
		if n==79: app.player.see("epilogue:trai-dat-an-toan")
		var win:DogBattle
		for z:int in 16:
			var cells:Array[int]=[]
			var field:=range(15,30); field.erase(22)
			var rng:=RandomNumberGenerator.new();rng.seed=58071+379*z
			if n>=80:
				for j in 4: cells.append(field.pop_at(rng.randi_range(0,field.size()-1)))
				cells.insert(z%5,22)
			else:
				field.append(22)
				for j in 5: cells.append(field.pop_at(rng.randi_range(0,field.size()-1)))
			var party:Array[Dictionary]=app.player.squad_for_stage(n) if n==78 else app.player.restoration_squad(n,app.player.state.team)
			var b:=DogBattle.create(Progression.stage_for_battle(n),cells,party,Progression.foe_pm(n))
			if b==null: ck(false,"M%d valid old formation"%n);return false
			if b.run().outcome=="won": win=b;break
		if win==null or not app.player.claim_stage(n,win).ok: ck(false,"actual M%d earned"%n);return false
	for st:String in app.player.unseen_stories(): app.player.see("story:"+st)
	ck(app.player.state.claimed==82 and app.player.owns_dom(),"genuine C13 dog survives")
	return true

func arrange(b: Control, desired: Array[int]) -> void:
	for i:int in desired.size():
		if b.formation[i] != desired[i]:
			await tile(b.formation[i]); await tile(desired[i])
	ck(b.formation==desired,"actual stage-local pointer formation")

func play(lang: String,dims: Vector2i) -> void:
	if not await fixture(lang,dims): app.queue_free();await anim();return
	var before_team:Array=app.player.state.team.duplicate()
	var old_form:Array[int]=[21,23,17,19,24]
	var early:Array[int]=[21,23,16,18,24]
	var final_cells:Array[int]=[15,18,16,19,29]
	# Negative fixture only (not represented as a natural endgame party). Route through real Main,
	# a legal one-owner setup cannot launch, then physical Team/Back and an intact real save.
	app.player.state.team=[before_team[0]]
	app.open_stage(83); await anim(8)
	var solo:Control=app.battle
	ck(solo!=null and solo.squad.size()==1 and solo.start_button.disabled,"single owner cannot start")
	ck(solo._text_label.text==Lamps.placement_tip(solo.sim,solo.squad),"single owner has explicit team direction")
	await photo("M83-single-owner-fixture")
	await press(solo.team_button)
	ck(app.screen_name=="team","single owner reaches actual Team")
	await press(app.screen.back_button)
	ck(app.screen_name=="battle" and app.battle.stage.id==83,"Team Back reopens same M83")
	await press(app.battle.back_button)
	ck(app.screen_name=="map" and app.screen.selected==83,"back always reaches map")
	app.player.state.team=before_team.duplicate()
	app.state.formation=old_form.duplicate()
	for n:int in range(83,87):
		app.go("map",{"stage":n})
		await anim(13)
		var m:Control=app.screen
		ck(m.selected==n and m.chapter==14,"authored map M"+str(n))
		ck(m.chapter_buttons[-1].text==("Lantern Garden" if lang=="en" else "Vườn đèn"),"chapter tab localized")
		if OS.get_environment("OVERDOGS_C14_APPROVED_TERRAIN")=="1":
			ck(not m._chapters[14].art_temporary and not "Nền tạm" in m.route_status.text and not "Temporary art" in m.route_status.text,"release-approved terrain, no temporary label")
		await photo("M%d-map"%n)
		var garden_path:="res://assets/bg/ground-vuon-den.webp"
		if ResourceLoader.exists(garden_path,"Texture2D"):
			ck(m._field.texture.resource_path==garden_path,"C14 map uses actual approved-source terrain")
			if n == 83:
				var box: Rect2=m._field.get_global_rect()
				var initial_scroll: int=m.trail_scroll.scroll_vertical
				for edge: int in [0,1]:
					m.trail_scroll.scroll_vertical=0 if edge==0 else int(m.trail_scroll.get_v_scroll_bar().max_value)
					await anim()
					ck(m._field.get_global_rect().is_equal_approx(box),"landmark remains fixed while trail scrolls")
					await photo("M83-map-scroll-"+str(edge))
				m.trail_scroll.scroll_vertical=initial_scroll
				await anim()
		await press(m.fight_button)
		var b:Control=app.battle
		if not is_instance_valid(b): ck(false,"map CTA opens stage");break
		b.finish_loading();await anim(8)
		if ResourceLoader.exists(garden_path,"Texture2D"):
			ck(b.board.background.resource_path==garden_path,"C14 board uses the same real terrain as map")
		var label:Label=b.find_child("RestorationStageHeading",true,false)
		ck(label!=null and label.text==OdLocale.text(GameData.stage(n).name),"localized whole heading M"+str(n))
		if label:
			ck(label.get_visible_line_count()==label.get_line_count() and label.get_line_count()<=2 and root.get_visible_rect().grow(1).encloses(label.get_global_rect()),"heading fully visible M"+str(n))
		if n!=84:
			var persisted: Array=app.state.formation.duplicate()
			await arrange(b,old_form)
			if b.sim==null: ck(false,"paired preview not null");break
			ck(b.sim.outcome=="preview" and b.sim.paired_holders==[-1,-1] and b.start_button.disabled,"unassigned setup remains editable")
			await photo("M%d-unassigned"%n)
			await press(b.start_button)
			ck(b.mode==b.Mode.SETUP and b.sim.tick==0,"disabled launch has no progress")
			await tile(17);await tile(16)
			ck(b.start_button.disabled and b.sim.paired_holders==[2,-1],"first assignment")
			ck(b._text_label.text==Lamps.placement_tip(b.sim,b.squad),"names the remaining shape")
			if n==83: await photo("M83-first-keeper")
			await tile(19);await tile(18)
			ck(not b.start_button.disabled and b.sim.paired_holders==[2,3],"two real owners assigned")
			ck(app.state.formation==persisted,"temporary assignment does not alter saved formation")
			await photo("M%d-ready"%n)
		else:
			ck(b.stage.goal=="hold" and b._lamp_bar==null,"M84 is original hold with its own HUD")
			await arrange(b,early)
		await press(b.start_button)
		ck(b.mode==b.Mode.FIGHT,"legal Start M"+str(n))
		if b.mode!=b.Mode.FIGHT: break
		await stage_win(b,n)
		if n==86 and b.sim.outcome=="lost":
			ck(b.sim.reason=="holder_ko" and app.player.state.claimed==85,"actual KO not settlement")
			await photo("M86-keeper-fell")
			await press(b.result_panel.formation_button)
			ck(b.mode==b.Mode.SETUP,"actual result retry")
			await arrange(b,final_cells)
			await photo("M86-retry-setup")
			await press(b.start_button)
			await stage_win(b,n)
		if b.sim.outcome!="won" or app.player.state.claimed!=n:
			ck(false,"canonical progressed M%d: outcome %s reason %s claimed %s" % [n,b.sim.outcome,b.sim.reason,app.player.state.claimed]); break
		if n==86:
			await press(b.result_panel.stats_button)
			await press(b.result_panel.list_button)
			ck(app.screen_name=="reward","real reward stack")
			if app.screen_name=="reward":
				app.screen.finish_reveal();await anim()
				await photo("M86-epilogue")
				var eps:Array=app.screen._presented_epilogues
				ck(eps.size()==1 and eps[0].id=="vuon-den-sang","new epilogue alone")
				await press(app.screen.home_button)
				ck("epilogue:vuon-den-sang" in app.player.state.seen,"read epilogue once")
	ck(app.player.state.team==before_team and app.player.owns_dom(),"no extra recruit/party replacement")
	app.queue_free();await anim()

func run() -> void:
	for lang in ["vi","en"]:
		for dims: Vector2i in [Vector2i(320,568),Vector2i(412,915)]:
			await play(lang,dims)
	var reason:=Lamps.result_line({"reason":"holder_ko","paired":{"ticks":0,"needed":20}})
	ck("fell" in reason,"KO reason localized")
	var battle_music=root.get_node_or_null("BattleMusic") as AudioStreamPlayer
	if battle_music:
		battle_music.stop(); battle_music.stream=null; battle_music.queue_free()
	await create_timer(0.5).timeout
	print("C14_MEASURED_RESET_TRANSITIONS ",resets_seen)
	print("C14_GARDEN_UI checks=%d failures=%d captures=%d renderer=%s"%[checks,failed,captures,DisplayServer.get_name()])
	quit(mini(failed,1))
