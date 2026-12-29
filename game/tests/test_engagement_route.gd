extends SceneTree
## Actual pointer route, no resource injection. Native screenshot optional via OD_ENGAGEMENT_OUT.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
const Report := preload("res://ui/battle_fx/report.gd")
var checks := 0
var failures := 0
var screenshot_dir := ""
var scenario_day := "2026-12-01"

func _initialize() -> void:
	run.call_deferred()

func ck(value: bool, why: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL engagement ", why)

func frames(n: int=5) -> void:
	for i: int in n: await process_frame

func click(at: Vector2) -> void:
	ck(root.get_visible_rect().has_point(at), "pointer in viewport")
	var e := InputEventMouseButton.new()
	e.position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	root.push_input(e,true)
	e = e.duplicate()
	e.pressed=false
	root.push_input(e,true)
	await frames()

func press(b: Button) -> void:
	if not is_instance_valid(b):
		ck(false,"missing button")
		return
	ck(b.is_visible_in_tree() and not b.disabled, "actual button enabled "+b.accessibility_name)
	ck(root.get_visible_rect().encloses(b.get_global_rect()), "entire button visible "+b.accessibility_name)
	await click(b.get_global_rect().get_center())

func cell(b: Battle, at: int) -> void:
	await click(b.board.global_position+b.board.centre(at))

func shot(name_: String) -> void:
	if screenshot_dir.is_empty() or DisplayServer.get_name()=="headless":return
	await frames(3)
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	ck(im.save_png(screenshot_dir.path_join(name_+".png"))==OK,"real framebuffer "+name_)

func run() -> void:
	screenshot_dir=OS.get_environment("OD_ENGAGEMENT_OUT")
	var gauge := Report.contribution({"damage":0,"shielded":0,"healed":0,"gauge_given":80,"gauge_cut":1440,"set_value":0},"")
	ck(gauge.contains("144%") and gauge.contains(OdLocale.text("lùi tổng %d%% thanh quái",144)), "aggregate gauge >100 explicitly total")
	ck(Battle.has_campaign_setup_tip(Progression.stage_for_battle(2)),"ordinary elimination preserves exact Map tip")
	ck(not Battle.has_campaign_setup_tip(Progression.stage_for_battle(8)),"hold-stage needs original Map preview")
	for n: int in range(1,GameData.stage_count()+1):
		var encounter:=Progression.stage_for_battle(n)
		if encounter.goal=="hold":
			ck(not Battle.has_campaign_setup_tip(encounter),"all hold stages keep Map preview M%d" % n)
	for spec: Array in [[Vector2i(320,568), "vi", true], [Vector2i(390,844), "en", false]]:
		root.size=spec[0]
		OdLocale.preference_path="user://engagement_%s_%d.cfg" % [spec[1], OS.get_process_id()]
		OdLocale.change(spec[1])
		var prefix: String = spec[1] + "_" + str(spec[0].x)
		var app: Control=MAIN.instantiate()
		app.save_directory="user://engagement_%s_%d" % [spec[1],OS.get_process_id()]
		scenario_day="2026-12-01"
		app.today=func()->String:return scenario_day
		app.playtest_enabled=false
		app.bench_enabled=false
		root.add_child(app)
		await frames()
		ck(app.screen_name=="intro","fresh save")
		for id: String in ["vang","bap","milo","vang"]:
			await press(app.screen._choices[id])
			var role: String=GameData.dog(id).role
			var expected: String=OdLocale.text(app.screen.STARTER_ROLE_CUE[role])
			ck(app.screen._role_label.text==expected and app.screen._role_icon.texture!=null, prefix+" role cue "+id)
			ck(app.screen._choices[id].accessibility_name.contains(OdLocale.text(Battle.Texts.ROLES[role])), "accessible role")
			ck(root.get_visible_rect().encloses(app.screen._role_label.get_global_rect()),"role cue inside viewport")
			if id=="bap":await shot(prefix+"-starter-role")
		for i: int in 3:
			var button: Button=app.screen.primary_button
			var deadline:=Time.get_ticks_msec()+1000
			while button.disabled and Time.get_ticks_msec()<deadline:await process_frame
			await press(button)
		await press(app.screen.stage_buttons[1])
		await press(app.screen.fight_button)
		var b: Battle=app.battle
		b.finish_loading()
		b.set_process(false)
		await frames()
		ck(b.board.tokens.filter(func(t: Battle.Board.UnitToken)->bool:return t.loaned).size()==4, "four actual loan tokens")
		ck(b._loan_row.visible and b._loan_count.text==OdLocale.text("Mượn %d",4),"header loan count")
		ck(not b.board.tokens[0].loaned,"starter token owned")
		await cell(b,b.board.coach_cell)
		await cell(b,b.board.coach_cell)
		await cell(b,b.formation[1])
		ck(b.board._card_title.text.contains(OdLocale.text(" · Mượn")),"selected loan card matches badge")
		await shot(prefix+"-loan-formation")
		await cell(b,b.formation[1])
		await press(b.start_button)
		b.skip_intro()
		for click_index in 3:
			if b.speed == 4: break
			await press(b.speed_button)
		for i: int in 8000:
			if b.mode==Battle.Mode.RESULT:break
			b._process(.125)
		await frames()
		ck(b.mode==Battle.Mode.RESULT and b.sim.outcome=="won","actual first win")
		if b.mode!=Battle.Mode.RESULT:
			app.free();continue
		ck(app.player.state.claimed==1 and app.player.state.rice==120 and app.player.state.stone==10 and app.player.state.dogs.has("muc"),"exact first grant")
		var p:=b.result_panel
		ck(p.list_button.visible and not p.stats_scroll.visible and p.home_button.visible and p.stats_button.visible,"saved arrival direct receipt alongside Yard/Stats")
		ck(p.list_button.text==OdLocale.text("Đón %s về đàn",GameData.dog("muc").name),"actual arrival label")
		var mvp_name: Label=p.find_child("MvpName",true,false)
		if p.mvp_id>=0:
			ck(mvp_name.text.contains(OdLocale.text(" · Mượn"))==bool(b._start_squad[p.mvp_id].loaned),"MVP uses pre-bout loan status")
		await shot(prefix+"-direct-receipt")
		await press(p.stats_button)
		var loan_row: Label=p.find_child("ContributionName_1",true,false)
		ck(loan_row.text.contains(OdLocale.text(" · Mượn")) and app.player.state.dogs.has("muc"),"recruited Mực still labeled loaned for completed fight")
		await press(p.stats_button)
		var earned: Dictionary=app.player.state.duplicate(true)
		await press(p.list_button) # one actual tap, no Stats/Yard required
		ck(app.screen_name=="reward" and app.screen.arrivals.has("muc"),"actual story receipt")
		var receipt_args: Dictionary=app.screen.args.duplicate(true)
		await press(app.screen.primary_button)
		ck(app.screen_name=="reward" and app.screen.map_button!=null,"receipt offers Map and direct placement")
		ck(app.screen.primary_button.text==OdLocale.text("Xếp cún · Màn %d",2),"exact stage CTA")
		ck(app.player.state.rice==earned.rice and app.player.state.stone==earned.stone,"receipt not claimed twice")
		if not screenshot_dir.is_empty():
			await create_timer(1.0).timeout # Capture fully revealed earned counts, not a tween intermediate.
		await shot(prefix+"-next-formation")
		if spec[2]:
			await press(app.screen.primary_button)
		else:
			await press(app.screen.map_button)
			ck(app.screen_name=="map" and app.screen.selected==2,"optional tactical map still available")
			await press(app.screen.fight_button)
		ck(app.screen_name=="battle" and app.battle.stage.id==2 and app.battle.mode==Battle.Mode.SETUP and app.battle.sim.tick==0,"next legal stage only setup, no auto-start")
		ck(app.battle._text_label.text==OdLocale.text(GameData.stage(2).tip),"exact next tactical hint")
		ck(app.battle.board.tokens.filter(func(t: Battle.Board.UnitToken)->bool:return t.loaned).size()==3 and not app.battle.board.tokens[1].loaned,"next stage Mực now owned, three loans remaining")
		await shot(prefix+"-next-tip")
		await press(app.battle.back_button)
		ck(app.screen_name=="map" and app.screen.selected==2 and app.player.state.claimed==1,"setup Back opens map without progressing")
		# Explicit clock/save test fixture reopens the exact earned receipt; no new rewards are granted.
		if not spec[2]:
			for day: int in range(2,7):
				scenario_day="2026-12-%02d" % day
				app.go("map",{"stage":2})
				await frames()
			ck(app.player.state.played==6 and not app.player.state.dogs.has("may"),"day six fixture no Mây yet")
			app.go("reward",receipt_args)
			await frames()
			await press(app.screen.primary_button)
			ck(app.screen.map_button!=null,"ordinary first receipt CTA before rollover")
			scenario_day="2026-12-07"
			await press(app.screen.primary_button)
			ck(app.screen_name=="map" and app.player.state.day==scenario_day and app.player.state.dogs.has("may"),"forward day rollover uses original map refresh and Mây")
			ck(app.player.state.played==7 and app.unsaved=="","day seven persisted")
			app.go("reward",receipt_args)
			await frames()
			while app.screen.skip_button!=null and app.screen.skip_button.is_visible_in_tree():
				await press(app.screen.skip_button)
			scenario_day="2026-12-06"
			await press(app.screen.primary_button)
			ck(app.screen_name=="map" and app.player.state.day==scenario_day and app.player.state.played==7,"clock rollback uses original map refresh, no extra played day")
			app.go("reward",receipt_args)
			await frames()
			app.store.stop_after="tmp_written"
			await press(app.screen.primary_button)
			ck(app.screen_name=="reward" and app.unsaved!="" and app.screen.map_button==null and app.screen._next_setup_stage==0,"story save failure offers no direct formation CTA")
			app.store.stop_after=""
			ck(app.player.state.rice==earned.rice and app.player.state.stone==earned.stone,"clock/save fixture does not duplicate earns")
		for node: Node in root.find_children("*","AudioStreamPlayer",true,false):
			node.stop()
			node.stream=null
		app.queue_free()
		await frames(8)
	print("%s engagement route %d/%d" % ["PASS" if failures==0 else "FAIL", checks-failures, checks])
	quit(int(failures>0))
