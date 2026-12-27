extends SceneTree
## Independent visual evidence. This is a late-game isolated fixture, not player data or full progression/release proof.
const Main := preload("res://ui/main.tscn")
const BoardScript := preload("res://ui/board.gd")
const ART := "res://assets/bg/ground-buu-tram.webp"
var checks := 0
var failures := 0
var captures := 0
var app: Control
var label := ""
var report := []
var out := OS.get_environment("OVERDOGS_C13_TERRAIN_EVIDENCE")

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL C13_TERRAIN "+label+" "+text)

func settle(n := 4) -> void:
	for i in n: await process_frame

func shot(tag: String, info: Dictionary) -> void:
	var rec := info.duplicate(true)
	rec["frame"] = label+"-"+tag+".png"
	rec["viewport"] = [root.size.x,root.size.y]
	report.append(rec)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	ck(img != null and img.get_size()==root.size, "actual framebuffer "+tag)
	if img != null:
		ck(img.save_png(out.path_join(rec.frame))==OK, "saved "+tag)
		captures += 1

func tap_at(pos: Vector2) -> void:
	ck(root.get_visible_rect().has_point(pos),"pointer within viewport "+str(pos))
	for down: bool in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index=MOUSE_BUTTON_LEFT; ev.position=pos; ev.pressed=down
		root.push_input(ev,true)
	await settle(5)

func click(btn: Button) -> void:
	var rect := btn.get_global_rect()
	ck(btn.is_visible_in_tree() and root.get_visible_rect().grow(1).encloses(rect),"CTA entirely visible "+str(rect))
	var scale_factor := root.get_final_transform().get_scale().abs()
	ck(rect.size.x*scale_factor.x>=43.99 and rect.size.y*scale_factor.y>=43.99,"44px touch CTA "+str(rect))
	await tap_at(rect.get_center())

func wheel(map: Control, direction: int) -> void:
	var where: Vector2=map.trail_scroll.get_global_rect().get_center()
	for down: bool in [true,false]:
		var ev:=InputEventMouseButton.new()
		ev.button_index=direction; ev.position=where; ev.pressed=down
		root.push_input(ev,true)
	await settle(3)

func scroll_select(map: Control,n: int) -> void:
	var btn: Button=map.stage_buttons[n]
	var clip: Rect2=map.trail_scroll.get_global_rect()
	for i in 24:
		if clip.grow(1).encloses(btn.get_global_rect()): break
		await wheel(map,MOUSE_BUTTON_WHEEL_UP if btn.get_global_rect().get_center().y<clip.get_center().y else MOUSE_BUTTON_WHEEL_DOWN)
	ck(clip.grow(1).encloses(btn.get_global_rect()),"stage visible by actual wheel M"+str(n))
	await click(btn); await settle(24)
	ck(map.selected==n,"stage selected by actual pointer M"+str(n))

func map_info(map: Control,selected: int) -> Dictionary:
	var bar: ScrollBar=map.trail_scroll.get_v_scroll_bar()
	var f: Rect2=map._field.get_global_rect()
	var w: Rect2=map._map_window.get_global_rect()
	var btn: Rect2=map.stage_buttons[selected].get_global_rect()
	var t: Texture2D=map._field.texture
	return {"field_offsets":[map._field.offset_left,map._field.offset_top,map._field.offset_right,map._field.offset_bottom],"stretch_mode":map._field.stretch_mode,"stage":selected,"texture":t.resource_path,"texture_px":[t.get_width(),t.get_height()],"field_rect":[f.position.x,f.position.y,f.size.x,f.size.y],"map_window_rect":[w.position.x,w.position.y,w.size.x,w.size.y],"stage_rect":[btn.position.x,btn.position.y,btn.size.x,btn.size.y],"scroll":bar.value,"scroll_max":maxf(0.,bar.max_value-bar.page),"status":map.route_status.text,"map_tint":map._field.modulate.to_html()}

func board_info(b: Control,n: int) -> Dictionary:
	var board: Control=b.board
	var t: Texture2D=board.background
	var r: Rect2=board.get_global_rect()
	return {"stage":n,"mode":b.mode,"texture":t.resource_path,"texture_px":[t.get_width(),t.get_height()],"board_rect":[r.position.x,r.position.y,r.size.x,r.size.y],"cell_px":board.cell_px,"foes":b.sim.stage.get("foes",[]).size(),"relay_next":b.sim.relay_next,"carrier":b.sim.relay_carrier,"sim_tick":b.sim.tick}

func board_cell(b: Control,n: int) -> void:
	var board: Control=b.board
	ck(board.cell_px*root.get_final_transform().get_scale().x>=43.99,"actual board cells >=44px")
	await tap_at(board.get_global_transform()*board.centre(n))

func case(lang: String, dims: Vector2i) -> void:
	root.size=dims
	label="%s-%d"%[lang,dims.x]
	var scratch:="user://c13-terrain-qa-%s-%d-%d"%[label,OS.get_process_id(),int(Time.get_unix_time_from_system()*1000000)]
	OdLocale.preference_path=scratch+".cfg"
	OdLocale.change(lang)
	app=Main.instantiate()
	app.save_directory=scratch; app.playtest_enabled=false; app.bench_enabled=false
	app.today=func() -> String: return "2026-12-27"
	root.add_child(app); await settle()
	app.player.set_dog_name("Vàng")
	for n in range(1,79):
		for ep: Dictionary in app.player.unseen_epilogues(): app.player.see("epilogue:"+str(ep.id))
		ck(app.player.claim_stage(n).ok,"fixture stage "+str(n))
	app.player.set_team(["milo","vang","bap","muc","lap"])
	for id: String in app.player.state.team:
		app.player.state.dogs[id].level=50; app.player.state.dogs[id].star=2
	for id: String in app.player.unseen_stories(): app.player.see("story:"+id)
	app.player.see("epilogue:trai-dat-an-toan")
	for n in [79,80,81]:
		var form: Array[int]=[]
		form.assign([22,15,19,20,24] if n!=80 else [22,16,18,25,29])
		var sim:=DogBattle.create(Progression.stage_for_battle(n),form,app.player.squad_for_stage(n),Progression.foe_pm(n))
		ck(sim.run().outcome=="won" and app.player.claim_stage(n,sim).ok,"real authored fixture win M"+str(n))
	var tex:=load(ART) as Texture2D
	ck(tex!=null and tex.get_size()==Vector2(640,640),"single expected terrain texture loaded")
	for n in [79,80,81,82]:
		ck(BoardScript.background_for(n)==tex and BoardScript.background_for(n).get_rid()==tex.get_rid(),"all stages same loaded native texture RID M"+str(n))
	app.state.formation=[20,16,18,25,29]
	app.go("map",{"stage":78}); await settle(16)
	var map: Control=app.screen
	await scroll_select(map,78)
	var prior_tex: Texture2D=map._field.texture
	var prior:=map_info(map,78)
	ck(prior_tex.resource_path=="res://assets/bg/map-khong-gian-sau.webp","old C12 direct Map physical texture")
	await shot("C12-direct-control",prior)
	app.go("map",{"stage":79}); await settle(16)
	map=app.screen
	ck(map._field.texture==tex and map._field.texture.get_rid()==tex.get_rid(),"actual Map shares texture instance")
	ck(not map.route_status.text.contains("Nền tạm") and not map.route_status.text.contains("Temporary art"),"reviewed release candidate no longer labels accepted terrain temporary")
	await scroll_select(map,79)
	await shot("map-M79",map_info(map,79))
	for i in 18:
		var bar_loop: ScrollBar=map.trail_scroll.get_v_scroll_bar()
		if bar_loop.value>=maxf(0.,bar_loop.max_value-bar_loop.page)-1.: break
		await wheel(map,MOUSE_BUTTON_WHEEL_DOWN)
	var v: ScrollBar=map.trail_scroll.get_v_scroll_bar()
	ck(v.value>=maxf(0.,v.max_value-v.page)-1.,"actual Map bottom scroll extreme")
	await shot("map-bottom-M79",map_info(map,79))
	await scroll_select(map,82)
	for i in 18:
		if v.value<=1.: break
		await wheel(map,MOUSE_BUTTON_WHEEL_UP)
	ck(v.value<=1.,"actual Map top scroll extreme")
	await shot("map-top-M82",map_info(map,82))
	var old_tab: Button=null
	for t: Button in map.chapter_buttons:
		if int(t.get_meta("chapter_id"))==12: old_tab=t
	ck(old_tab!=null,"previous C12 tab exists on actual Map")
	if old_tab!=null:
		await click(old_tab); await settle(24)
		await scroll_select(map,78)
		var after:=map_info(map,78)
		ck(map._field.texture==prior_tex and int(map.chapter)==12,"in-place C13 to C12 restores original texture")
		ck(prior.map_tint==after.map_tint and prior.stretch_mode==after.stretch_mode,"older chapter native tint and stretch restored")
		for i in 4:
			ck(absf(float(prior.field_offsets[i])-float(after.field_offsets[i]))<1.5,"older chapter restored field offset "+str(i))
			ck(absf(float(prior.field_rect[i])-float(after.field_rect[i]))<1.5,"older chapter restored field geometry "+str(i))
		await shot("C12-restored-after13",after)
	for n in [79,80,81,82]:
		app.go("map",{"stage":n}); await settle(12)
		map=app.screen
		await scroll_select(map,n)
		await click(map.fight_button)
		var b: Control=app.battle
		ck(b!=null,"actual Map opened board "+str(n))
		if b==null: continue
		b.finish_loading(); await settle(10)
		ck(b.board.background==tex and b.board.background.get_rid()==tex.get_rid(),"actual Board shares the physical Map resource")
		ck(b.sim.stage.id==n,"authored stage id")
		ck(b.board.cell_px*root.get_final_transform().get_scale().x>=43.99,"physical Board >=44px")
		await shot("M%d-setup"%n,board_info(b,n))
		if n>=80:
			ck(b.start_button.disabled and b.sim.relay_carrier<0,"empty satchel disables Start")
			await board_cell(b,20); await board_cell(b,22)
			ck(not b.start_button.disabled and b.sim.relay_carrier>=0,"placed carrier legal")
		await click(b.start_button)
		ck(b.mode==b.Mode.FIGHT,"actual fight started "+str(n))
		b.set_process(false); b.skip_intro(); await settle()
		await shot("M%d-fight"%n,board_info(b,n))
		if n in [80,82]:
			for j in range(160):
				if b.sim.relay_next>=1 or not b.sim.outcome.is_empty(): break
				b.step_sim(); b.flush(); b._update_status()
			ck(b.sim.relay_next>=1,"real first checkpoint visited "+str(n))
			for f in 4:
				b.board.advance(100.,1)
				await settle(1)
			await shot("M%d-stamp"%n,board_info(b,n))
		# Intentionally leave ongoing encounter; no claim/receipt issued by this art test.
		app.go("map",{"stage":n}); await settle()
	ck(app.player.state.claimed==81 and not app.player.owns_dom(),"visual fixture leaves M82 unearned and save isolated")
	app.queue_free(); await settle(15)

func run() -> void:
	ck(DisplayServer.get_name()=="X11","not headless; actual X11 rendered framebuffer")
	await case("vi",Vector2i(320,568))
	await case("en",Vector2i(412,915))
	await create_timer(.7).timeout
	var f:=FileAccess.open(out.path_join("geometry.json"),FileAccess.WRITE)
	if f!=null:
		f.store_string(JSON.stringify({"captures":report,"checks":checks,"failures":failures,"renderer":DisplayServer.get_name(),"fixture":"M81 frontier, late-game level50/star2 test fixture; no production save/earned claim"}, "\t"))
		f.close()
	else: ck(false,"geometry receipt")
	print("C13_TERRAIN checks=%d failures=%d captures=%d renderer=%s"%[checks,failures,captures,DisplayServer.get_name()])
	quit(1 if failures else 0)
