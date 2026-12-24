extends "probe70.gd"
## Real native UI through world relay hold and boss, no screenshot or player metric.
func audit_world(n:int, lang:String) -> void:
	app.go("map",{"stage":n});await frames()
	var screen:Control=app.screen
	var name_text:="Trạm băng" if n==71 else "Đài tín hiệu"
	var en_name:=OdLocale.text(name_text)
	var info:=texts(screen._info)
	var expect_rice:=100+20*n
	ck(screen.selected==n and not screen.stage_buttons[n].disabled,"C1 actual map stage")
	ck((en_name if lang=="en" else name_text) in info and Player.group(expect_rice) in info and ("10 stones" if lang=="en" else "10 đá") in info,"C1 localized actual preview")
	ck(screen.stage_buttons[71].size.is_equal_approx(Vector2(58,58)),"C1 normal stage71")
	if GameData.stage_count()==72:
		ck(screen.stage_buttons[72].size.is_equal_approx(Vector2(96,96)) and ("Boss 72" if lang=="en" else "Trùm 72") in texts(screen.stage_buttons[72]),"C1 actual localized boss72")
		ck(n==72 or screen.stage_buttons[72].disabled,"C1 authored future boss locked")
	ck(not screen.stage_buttons.has(GameData.stage_count()+1),"C1 no fake stage beyond authored")
	visible_geometry(screen.fight_button,app._host,"C1 CTA whole in host",true)
	note("C1 %d route='%s' info='%s' CTA=%s host=%s"%[n,screen.route_status.text,info,screen.fight_button.get_global_rect(),app._host.get_global_rect()])
	var before_rice:int=app.player.state.rice
	var before_stone:int=app.player.state.stone
	var before_shards:Dictionary=app.player.state.shards.duplicate(true)
	screen.fight_button.pressed.emit();await frames()
	var b:BattleScreen=app.battle
	ck(b!=null and b.stage.id==n,"C3 correct actual battle")
	if b==null:return
	b.finish_loading();b.set_process(false);await frames()
	var board:=b.board
	visible_geometry(b.start_button,app._host,"C3 start",true)
	visible_geometry(b._text_label,app._host,"C3 rule tip")
	ck(("Mirror" in b._text_label.text or "mirror" in b._text_label.text) if lang=="en" else "Giáp gương" in b._text_label.text,"C3 localized mechanic")
	if n==71:
		ck(("Hold 2/3" in b._text_label.text or "hold 2/3" in b._text_label.text) if lang=="en" else "Giữ 2/3" in b._text_label.text,"C3 hold advice")
	var actor:String=String(b.stage.mirror_actor);var start_side:int=int(b.stage.mirror_initial_side)
	ck(start_side==(1 if n==71 else -1),"C3 actual authored initial flank")
	var token:Control
	for t in board.tokens:
		if t.unit.roster_id==actor:token=t;break
	ck(token!=null and token.shown_mirror_side==start_side and token.shown_mirror_pending==0,"C3 actual initial bracket current only")
	if token==null:return
	marker_bounds(b,token,"C3 initial")
	board.cell_buttons[token.unit.cell].pressed.emit();await frames()
	visible_geometry(board.card,board,"C3 real foe card")
	var foe_name:="Bọ Gương" if n==71 else "Cự Giáp Cực Quang"
	ck(OdLocale.text(foe_name) in texts(board.card),"C3 localized actual foe card")
	note("C3 rule='%s' card='%s'"%[b._text_label.text,texts(board.card)])
	b.start_button.pressed.emit();b.speed_buttons[4].pressed.emit();b.skip_intro();await frames()
	visible_geometry(b.pause_button,app._host,"C4 pause",true)
	if n==71:
		ck(b.sim.stakes.size()==3,"C4 actual 3 stakes")
		note("C4 stakes=%s status='%s'"%[b.sim.stakes,b._clock_label.text])
	var pending:=0;var before_side:=0;var warning_tick:=-1
	var warned:Array[int]=[];var flipped:Array[int]=[]
	for i:int in 8400:
		if b.mode==BattleScreen.Mode.RESULT:break
		b._process(.125)
		for t in board.tokens:
			if t.unit.roster_id!=actor or t.shown_hp<=0:continue
			if t.shown_mirror_pending!=0 and pending==0:
				before_side=t.shown_mirror_side;pending=t.shown_mirror_pending;warning_tick=b.sim.tick
				ck(pending==-before_side,"C4 actual pending opposite current")
				if not warned.has(pending):
					warned.append(pending)
					marker_bounds(b,t,"C4 live pending")
					note("C4 real warning tick=%d current=%d pending=%d"%[warning_tick,before_side,pending])
			elif pending!=0 and t.shown_mirror_pending==0 and t.shown_mirror_side!=before_side:
				ck(t.shown_mirror_side==pending and b.sim.tick>warning_tick,"C4 actual flip warned side after warning")
				if not flipped.has(pending):
					flipped.append(pending)
					marker_bounds(b,t,"C4 live flipped")
					note("C4 real flip tick=%d current=%d pending0"%[b.sim.tick,t.shown_mirror_side])
				pending=0
	await frames()
	ck(warned.has(1) and warned.has(-1) and flipped.has(1) and flipped.has(-1),"C4 both actual warned and flipped sides")
	ck(b.mode==BattleScreen.Mode.RESULT and b.sim.outcome=="won","C5 actual victory")
	if n==71:ck(b.sim.hold_ms[0]==DogBattle.HOLD_MS and b.sim.reason=="hold-target","C4 20s hold actually complete")
	if b.result_panel==null:return
	var panel:=b.result_panel;var title:Label=panel.title_label
	var exp:="VICTORY" if lang=="en" else "THẮNG"
	ck(String(title.tr(title.text))==exp and title.get_total_character_count()==exp.length(),"C5 shaped actual result title")
	visible_geometry(title,app._host,"C5 title")
	visible_geometry(panel.replay_button,app._host,"C5 replay",true)
	visible_geometry(panel.formation_button,app._host,"C5 formation",true)
	visible_geometry(panel.list_button,app._host,"C5 return",true)
	for line:Label in panel.rows:visible_geometry(line,app._host,"C5 contribution")
	ck(app.player.state.rice==before_rice+expect_rice and app.player.state.stone==before_stone+10 and app.player.state.shards==before_shards,"C5 actual money/no shards")
	note("C5 actual stage%d win tick=%d result='%s' shaped=%s"%[n,b.sim.tick,texts(panel),title.tr(title.text)])
	panel.list_button.pressed.emit();await frames()
	ck(app.screen_name=="reward","C5 actual reward screen")
	if app.screen_name=="reward":
		app.screen.finish_reveal();await frames()
		var got:=texts(app.screen)
		ck(Player.group(expect_rice) in got and ("10 forge stones" if lang=="en" else "10 đá rèn") in got,"C5 actual visible reward")
		visible_geometry(app.screen.home_button,app._host,"C5 reward home",true)
		note("C5 reward='%s'"%got)

func _run() -> void:
	if GameData.stage_count() not in [71,72]:printerr("Expected frozen 71/72-stage candidate");quit(2);return
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang:String in ["vi","en"]:
			root.size=dims;ck(OdLocale.change(lang)==OK,"locale set")
			for n:int in range(71,GameData.stage_count()+1):
				current="%s %s stage%d"%[dims,lang,n]
				var dir:=scratch.path_join(current.replace(" ",""))
				world_fixture(dir,n,"muc");await mount(dir)
				app.state.formation.assign([15,19,17,25,29] if n==71 else [15,17,19,25,29])
				await audit_world(n,lang)
	if is_instance_valid(app):app.free()
	await frames(24)
	print("ZW through %d UI %d/%d checks failures=%d observations=%d HEADLESS ONLY"%[GameData.stage_count(),ck_n-fail_n,ck_n,fail_n,notes])
	quit(0 if fail_n==0 else 1)
