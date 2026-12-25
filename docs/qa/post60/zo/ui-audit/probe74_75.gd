extends "probe73.gd"
## Native actual hold and boss UI proof, same magnet helpers.
func audit_orbit(n:int,lang:String) -> void:
	app.go("map",{"stage":n});await frames()
	var screen:Control=app.screen;var chapter:=tab(screen,11)
	ck(chapter!=null and screen.chapter_scroll.get_global_rect().grow(1.).encloses(chapter.get_global_rect()),"C1 actual 11th active tab full")
	var name_text:="Vành đai vệ tinh" if n==74 else "Trạm chắn"
	var info:=texts(screen._info)
	var expect_rice:=100+20*n
	ck(screen.selected==n and not screen.stage_buttons[n].disabled,"C1 actual stage selected")
	ck(OdLocale.text(name_text) in info and Player.group(expect_rice) in info and ("10 stones" if lang=="en" else "10 đá") in info,"C1 localized preview")
	ck(screen.stage_buttons[74].size.is_equal_approx(Vector2(58,58)),"C1 normal74 map marker")
	if GameData.stage_count()==75:
		ck(screen.stage_buttons[75].size.is_equal_approx(Vector2(96,96)) and ("Boss 75" if lang=="en" else "Trùm 75") in texts(screen.stage_buttons[75]),"C1 actual boss75 localized marker")
		ck(n==75 or screen.stage_buttons[75].disabled,"C1 authored boss75 remains locked")
	ck(not screen.stage_buttons.has(GameData.stage_count()+1),"C1 no fake future stage")
	visible_geometry(screen.fight_button,app._host,"C1 fight CTA fully in host",true)
	note("C1 %d tab=%s scroll=%s info='%s' CTA=%s host=%s"%[n,chapter.get_global_rect(),screen.chapter_scroll.get_global_rect(),info,screen.fight_button.get_global_rect(),app._host.get_global_rect()])
	var before_rice:int=app.player.state.rice;var before_stone:int=app.player.state.stone
	var before_shards:Dictionary=app.player.state.shards.duplicate(true)
	screen.fight_button.pressed.emit();await frames()
	var b:BattleScreen=app.battle
	ck(b!=null and b.stage.id==n,"C3 real native setup")
	if b==null:return
	b.finish_loading();b.set_process(false);await frames()
	var board:=b.board
	visible_geometry(b.start_button,app._host,"C3 start CTA",true)
	visible_geometry(b._text_label,app._host,"C3 setup rule")
	ck(("Magnetic field" if lang=="en" else "Từ trường") in b._text_label.text,"C3 localized magnet tip")
	if n==74:
		ck(("Hold 2/3" if lang=="en" else "Giữ 2/3") in b._text_label.text,"C3 localized hold advice")
	else:
		ck(("Concealment" if lang=="en" else "Vùng che") in b._text_label.text,"C3 localized conceal advice")
		ck(b.stage.get("conceal_cells",[])==[6,7,8,11,12,13],"C3 actual preserved conceal strips")
	var anchor:=int(b.stage.magnet_anchor);var radius:=int(b.stage.magnet_radius)
	var zone:=expected_zone(anchor,radius)
	ck(anchor==12 and radius==(2 if n==74 else 3) and board.magnet_warning_cells()==zone,"C3 exact authored footprint separate anchor")
	ck(board.danger_cells().is_empty(),"C3 magnet footprint not damage danger")
	magnet_geometry(b,"C3 setup")
	for c:int in zone:visible_geometry(board.cell_buttons[c],board,"C3 actual footprint cell %d"%c)
	note("C3 %d setup footprint=%s damage_danger=%s conceal=%s rule='%s'"%[n,zone,board.danger_cells(),b.stage.get("conceal_cells",[]),b._text_label.text])
	for u:DogUnit in board.sim.units:
		if u.roster_id!=("bo-tu" if n==74 else "ken-nhat-thuc"):continue
		board.cell_buttons[u.cell].pressed.emit();await frames()
		visible_geometry(board.card,board,"C3 actual foe card")
		ck(OdLocale.text("Bọ Từ" if n==74 else "Kén Nhật Thực") in texts(board.card),"C3 actual localized foe card")
		note("C3 actual card='%s'"%texts(board.card));break
	b.start_button.pressed.emit();b.speed_buttons[4].pressed.emit();b.skip_intro();await frames()
	visible_geometry(b.pause_button,app._host,"C4 pause",true)
	ck(board.magnet_warning_cells().is_empty(),"C4 before warning footprint inactive")
	if n==74:
		ck(b.sim.stakes.size()==3,"C4 actual three stakes")
		note("C4 actual stakes=%s status='%s'"%[b.sim.stakes,b._clock_label.text])
	var saw_warn:=false;var saw_clear:=false;var warning_tick:=-1
	for i:int in 8400:
		if b.mode==BattleScreen.Mode.RESULT:break
		b._process(.125)
		var armed:=false
		for t in board.tokens:
			if t.shown_hp>0 and t.shown_magnet_armed:armed=true;break
		if armed and not saw_warn:
			saw_warn=true;warning_tick=b.sim.tick
			ck(board.magnet_warning_cells()==zone and board.danger_cells().is_empty(),"C4 actual armed fixed footprint separate damage")
			magnet_geometry(b,"C4 live warning")
			note("C4 %d shown warning tick=%d footprint=%s danger=%s"%[n,warning_tick,board.magnet_warning_cells(),board.danger_cells()])
		elif saw_warn and not armed and not saw_clear and b.sim.tick>warning_tick:
			saw_clear=true;ck(board.magnet_warning_cells().is_empty(),"C4 shown release clears")
			note("C4 %d shown footprint clear at tick=%d"%[n,b.sim.tick])
	await frames()
	ck(saw_warn and saw_clear,"C4 actual warning/release")
	ck(b.mode==BattleScreen.Mode.RESULT and b.sim.outcome=="won","C5 actual victory")
	if n==74:ck(b.sim.hold_ms[0]==DogBattle.HOLD_MS and b.sim.reason=="hold-target","C4 actual 20s hold")
	if b.result_panel==null:return
	var panel:=b.result_panel;var title:Label=panel.title_label;var exp:="VICTORY" if lang=="en" else "THẮNG"
	ck(String(title.tr(title.text))==exp and title.get_total_character_count()==exp.length(),"C5 actual shaped title")
	visible_geometry(title,app._host,"C5 title")
	visible_geometry(panel.replay_button,app._host,"C5 replay",true)
	visible_geometry(panel.formation_button,app._host,"C5 formation",true)
	visible_geometry(panel.list_button,app._host,"C5 return",true)
	for line:Label in panel.rows:visible_geometry(line,app._host,"C5 contribution")
	ck(app.player.state.rice==before_rice+expect_rice and app.player.state.stone==before_stone+10 and app.player.state.shards==before_shards,"C5 actual reward no shards")
	note("C5 %d win ticks=%d result='%s' shaped=%s"%[n,b.sim.tick,texts(panel),title.tr(title.text)])
	panel.list_button.pressed.emit();await frames()
	ck(app.screen_name=="reward","C5 actual reward route")
	if app.screen_name=="reward":
		app.screen.finish_reveal();await frames()
		var got:=texts(app.screen)
		ck(Player.group(expect_rice) in got and ("10 forge stones" if lang=="en" else "10 đá rèn") in got,"C5 native visible reward")
		visible_geometry(app.screen.home_button,app._host,"C5 reward home",true)
		note("C5 reward='%s'"%got)

func _run() -> void:
	if GameData.stage_count() not in [74,75]:printerr("Expected frozen 74/75 campaign");quit(2);return
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang:String in ["vi","en"]:
			root.size=dims;ck(OdLocale.change(lang)==OK,"locale set")
			for n:int in range(74,GameData.stage_count()+1):
				current="%s %s stage%d"%[dims,lang,n]
				var dir:=scratch.path_join(current.replace(" ",""))
				orbit_fixture(dir,n);await mount(dir)
				app.state.formation.assign([16,18,15,25,29])
				await audit_orbit(n,lang)
	if is_instance_valid(app):app.free()
	await frames(24)
	print("ZO through %d UI %d/%d failures=%d observations=%d HEADLESS ONLY"%[GameData.stage_count(),ck_n-fail_n,ck_n,fail_n,notes])
	quit(0 if fail_n==0 else 1)
