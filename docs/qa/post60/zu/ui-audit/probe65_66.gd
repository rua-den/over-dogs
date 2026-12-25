extends "probe64.gd"
## Actual native authored stage65/66 UI route. No graphics output, no human/FPS proof.
const Pacing := preload("res://tools/balance/pacing.gd")

func write_route_fixture(dir: String, n: int) -> void:
	var st := SaveStore.default_state()
	var p := Player.new(st.player,func() -> String: return TODAY)
	p.claim_daily()
	for i: int in range(1,n):
		Pacing.spend(p,{})
		assert(p.claim_stage(i).ok)
		if i==60: p.see(EPILOGUE)
	Pacing.spend(p,{})
	for id: String in p.unseen_stories(): p.see("story:"+id)
	p.state.imported = true
	p.state.sound = false
	st.formation.assign([16,18,17,26,28] if n==65 else [15,19,17,20,24])
	st.speed=4
	assert(SaveStore.new(dir).save_state(st)==OK)

func audit_new(n:int, lang:String) -> void:
	app.go("map",{"stage":n})
	await frames()
	var screen:Control=app.screen
	var expect_name: String = ("Elevated station" if lang=="en" else "Ga trên cao") if n==65 else ("Pump station" if lang=="en" else "Trạm bơm")
	var info:=texts(screen._info)
	var expect_rice := 100+20*n
	ck(screen.selected==n and not screen.stage_buttons[n].disabled,"C1 selected actual stage")
	ck(expect_name in info and Player.group(expect_rice) in info and ("10 stones" if lang=="en" else "10 đá") in info,"C1 actual name/preview: "+info)
	ck(screen.stage_buttons[66].size.is_equal_approx(Vector2(96,96)) and ("Boss 66" if lang=="en" else "Trùm 66") in texts(screen.stage_buttons[66]),"C1 exact boss label+96px")
	ck(screen.stage_buttons[65].size.is_equal_approx(Vector2(58,58)),"C1 hold stage not mislabeled boss")
	ck(n==66 or screen.stage_buttons[66].disabled,"C1 future boss locked before65")
	ck(not screen.stage_buttons.has(67),"C1 no fake stage67")
	visible_geometry(screen.fight_button,app._host,"C1 fight CTA",true)
	note("C1 %d route='%s' map info='%s'"%[n,screen.route_status.text,info])
	var before_rice:int=app.player.state.rice
	var before_stone:int=app.player.state.stone
	screen.fight_button.pressed.emit()
	await frames()
	var b:BattleScreen=app.battle
	ck(b!=null and b.stage.id==n,"C3 native battle setup correct stage")
	if b==null:return
	b.finish_loading();b.set_process(false)
	await frames()
	var board:=b.board
	var s:float=board.cell_px
	visible_geometry(b.start_button,app._host,"C3 start",true)
	visible_geometry(b._text_label,app._host,"C3 rule tip")
	note("C3 %d board=%s cell=%f tip='%s'"%[n,board.get_global_rect(),s,b._text_label.text])
	ck((("Hold 2/3" in b._text_label.text or "hold 2/3" in b._text_label.text) if lang=="en" else "Giữ 2/3" in b._text_label.text) if n==65 else (("Cable" in b._text_label.text or "cable" in b._text_label.text) if lang=="en" else "Dây cáp" in b._text_label.text),"C3 localized real setup rule")
	var shape_r:=clampf(s*.067,3.0,6.0)*1.6 if n==65 else clampf(s*.1,4.,8.)
	var top:=.18*s-shape_r
	var bottom:=.18*s+shape_r
	ck(top>=0.0 and bottom<=s-15.0 and board._terrain_marks.get_index()>board._units_layer.get_index() and board._terrain_marks.get_index()<board._fx_layer.get_index(),"C3 static marker source geometry away from HP and above unit")
	note("C3 %d marker y=%f..%f/HP strip %f sources (shape proof not screenshot)"%[n,top,bottom,s-15.0])
	var cells:Array=board.sim.stage.get("light_cells",[]) if n==65 else board.sim.stage.get("cable_poles",[])
	ck(cells==GameData.stage(n).get("light_cells" if n==65 else "cable_poles",[]),"C3 exact marker cell set")
	for cell:int in cells:
		visible_geometry(board.cell_buttons[cell],board,"C3 actual marker cell %d"%cell)
	for u:DogUnit in board.sim.units:
		if u.roster_id!=("buom-den" if n==65 else "nhen-cap"):continue
		board.cell_buttons[u.cell].pressed.emit()
		await frames()
		visible_geometry(board.card,board,"C3 actual foe card")
		var card_text:=texts(board.card)
		var expected_foe:=("Lamp moth" if lang=="en" else "Bướm Đèn") if n==65 else ("Cable spider" if lang=="en" else "Nhện Cáp")
		ck(expected_foe in card_text,"C3 localized foe name")
		note("C3 actual foe card='%s'"%card_text)
		break
	b.start_button.pressed.emit();b.speed_buttons[4].pressed.emit();b.skip_intro()
	await frames()
	visible_geometry(b.pause_button,app._host,"C4 pause",true)
	if n==65:
		ck(b.sim.stakes.size()==3,"C4 actual three stake cells")
		note("C4 actual stakes=%s status='%s'"%[b.sim.stakes,b._clock_label.text])
	var warned:=false
	for i:int in 8400:
		if b.mode==BattleScreen.Mode.RESULT:break
		b._process(.125)
		if n==66 and not warned:
			for token in board.tokens:
				if token.shown_hp>0 and token.shown_cable_armed:
					var range_cells:=board.danger_cells()
					ck(range_cells==[16,17,18],"C4 real armed UI marks exact inclusive span, edges safe")
					for cell:int in range_cells:
						ck(board.get_global_rect().grow(.1).encloses(Rect2(board.get_global_rect().position+board.cell_position(cell),Vector2(s,s))),"C4 danger region in visible board")
					note("C4 actual warning tick=%d cells=%s boss=%s (displayed armed state)"%[b.sim.tick,range_cells,token.unit.name])
					warned=true;break
	await frames()
	ck(n!=66 or warned,"C4 actual cable warn witnessed")
	ck(b.mode==BattleScreen.Mode.RESULT and b.sim.outcome=="won","C5 actual authored fight victory")
	if n==65:ck(b.sim.hold_ms[0]==DogBattle.HOLD_MS and b.sim.reason=="hold-target","C4 hold timer complete")
	if b.result_panel==null:return
	var panel:=b.result_panel;var title:Label=panel.title_label
	var expected_title:="VICTORY" if lang=="en" else "THẮNG"
	ck(String(title.tr(title.text))==expected_title and title.get_total_character_count()==expected_title.length(),"C5 actual result title shaped")
	visible_geometry(title,app._host,"C5 title")
	visible_geometry(panel.replay_button,app._host,"C5 replay",true)
	visible_geometry(panel.formation_button,app._host,"C5 formation",true)
	visible_geometry(panel.list_button,app._host,"C5 return",true)
	for line:Label in panel.rows:
		visible_geometry(line,app._host,"C5 contribution")
	ck(app.player.state.rice==before_rice+expect_rice and app.player.state.stone==before_stone+10,"C5 actual native reward matches preview")
	note("C5 %d ticks=%d result='%s' shaped_title=%s"%( [n,b.sim.tick,texts(panel),title.tr(title.text)]))
	panel.list_button.pressed.emit();await frames()
	ck(app.screen_name=="reward","C5 actual reward screen")
	if app.screen_name=="reward":
		app.screen.finish_reveal();await frames()
		var got:=texts(app.screen)
		ck(Player.group(expect_rice) in got and ("10 forge stones" if lang=="en" else "10 đá rèn") in got,"C5 reward amount actual visible")
		visible_geometry(app.screen.home_button,app._host,"C5 reward home",true)
		note("C5 %d reward='%s'"%[n,got])

func _run() -> void:
	if GameData.stage_count()!=66:printerr("Expected frozen 66-stage candidate");quit(2);return
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang:String in ["vi","en"]:
			root.size=dims;ck(OdLocale.change(lang)==OK,"locale set")
			for n:int in [65,66]:
				current="%s %s stage%d"%[dims,lang,n]
				var dir:=scratch.path_join(current.replace(" ",""))
				write_route_fixture(dir,n);await mount(dir)
				await audit_new(n,lang)
	if is_instance_valid(app):app.free()
	await frames(24)
	print("ZU65/66 UI %d/%d checks, failures=%d observations=%d HEADLESS ONLY"%[ck_n-fail_n,ck_n,fail_n,notes])
	quit(0 if fail_n==0 else 1)
