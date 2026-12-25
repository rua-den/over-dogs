extends "../../zu/ui-audit/probe64.gd"
## Z-N real native UI, a synthetic canonical-budget profile for layout, not earned test.
const Pacing := preload("res://tools/balance/pacing.gd")
const WIND_FORM: Array[int]=[16,18,17,26,28]

func write_wind_fixture(dir:String, n:int, weak:bool=false) -> void:
	var st:=SaveStore.default_state()
	var p:=Player.new(st.player,func()->String:return TODAY)
	p.claim_daily()
	for i:int in range(1,n):
		Pacing.spend(p,{})
		assert(p.claim_stage(i).ok)
		if i==60:p.see(EPILOGUE)
	Pacing.spend(p,{})
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.imported=true
	p.state.sound=false
	if weak:
		for dog:Dictionary in p.state.dogs.values():
			dog.level=1;dog.star=1;dog.gear={}
		for k:String in GameData.SLOTS:p.state.slots[k]=0
	st.formation.assign(WIND_FORM)
	st.speed=4
	assert(SaveStore.new(dir).save_state(st)==OK)

func audit_wind(lang:String, win:bool) -> void:
	app.go("map",{"stage":67});await frames()
	var screen:Control=app.screen
	var chapter:=tab(screen,9)
	ck(chapter!=null and not chapter.disabled and screen.selected==67,"C1 chapter9 unlocked/open67")
	ck(chapter.text==("Vietnam regions" if lang=="en" else "Liên vùng Việt Nam"),"C1 localized chapter")
	ck(screen.stage_buttons[67].size.is_equal_approx(Vector2(58,58)) and not screen.stage_buttons[67].disabled,"C1 ordinary map current")
	ck(not screen.stage_buttons.has(68) or screen.stage_buttons[68].disabled,"C1 future locked")
	ck(not screen.stage_buttons.has(GameData.stage_count()+1),"C1 no fake stage")
	visible_geometry(screen.fight_button,app._host,"C1 fight CTA",true)
	var t:=texts(screen._info)
	ck(("Cloud Pass" if lang=="en" else "Đèo mây") in t and Player.group(1440) in t and ("10 stones" if lang=="en" else "10 đá") in t,"C1 exact map preview")
	note("C1 host=%s route='%s' info='%s'"%[app._host.size,screen.route_status.text,t])
	var before_rice:int=app.player.state.rice
	var before_stone:int=app.player.state.stone
	screen.fight_button.pressed.emit();await frames()
	var b:BattleScreen=app.battle
	ck(b!=null and b.stage.id==67,"C3 actual native setup stage67")
	if b==null:return
	b.finish_loading();b.set_process(false);await frames()
	var board:=b.board
	var cell:float=board.cell_px
	visible_geometry(b.start_button,app._host,"C3 start CTA",true)
	visible_geometry(b._text_label,app._host,"C3 wind rule tip")
	ck(("Wind" in b._text_label.text or "wind" in b._text_label.text) if lang=="en" else "Gió" in b._text_label.text,"C3 actual localized setup tip")
	ck(board.sim.stage.gust_pattern==[{"row":3,"direction":1}],"C3 exact row + direction")
	var fit_r:=clampf(cell*.11,4.,8.) if GameData.stage_count()==67 else maxf(2.5,minf(cell*.09,(cell*.5-24.)/1.2))
	var left:=.5*cell-1.2*fit_r
	var right:=.5*cell+1.2*fit_r
	var y1:=.18*cell-fit_r;var y2:=.18*cell+fit_r
	ck(y1>=0 and y2<=cell-15 and left>=2*maxf(5.,cell*.09)+3. and right<=cell-22.,"C3/4 nominal arrow bounds clear HP/faction/status")
	ck(board._terrain_marks.get_index()>board._units_layer.get_index() and board._terrain_marks.get_index()<board._fx_layer.get_index(),"C3/4 marker layer above unit/below fx")
	note("C3 board=%s cell=%f arrow nominal x=%f..%f y=%f..%f, HP start=%f, left faction end=%f right status start=%f, pat=%s tip='%s'"%[board.get_global_rect(),cell,left,right,y1,y2,cell-15.,2*maxf(5.,cell*.09)+3.,cell-22.,board.sim.stage.gust_pattern,b._text_label.text])
	for i:int in range(15,20):visible_geometry(board.cell_buttons[i],board,"C3 warned row cell %d"%i)
	for u:DogUnit in board.sim.units:
		if u.roster_id!="bo-ken-gio":continue
		board.cell_buttons[u.cell].pressed.emit();await frames()
		visible_geometry(board.card,board,"C3 real wind foe card")
		note("C3 foe card='"+texts(board.card)+"'")
		ck(("Gust beetle" if lang=="en" else "Bọ Kèn Gió") in texts(board.card),"C3 localized wind foe")
		break
	b.start_button.pressed.emit();b.speed_buttons[4].pressed.emit();b.skip_intro();await frames()
	visible_geometry(b.pause_button,app._host,"C4 pause CTA",true)
	var seen_warn:=false
	var seen_release:=false
	var armed_tick:=-1
	for i:int in 8000:
		if b.mode==BattleScreen.Mode.RESULT:break
		b._process(.125)
		if win:
			var active:bool=false
			for token in board.tokens:
				if token.shown_hp>0 and token.shown_gust_index>=0:
					active=true
					if not seen_warn:
						seen_warn=true;armed_tick=b.sim.tick
						var danger:=board.danger_cells()
						ck(token.shown_gust_index==0 and danger==[15,16,17,18,19],"C4 actual armed native row3 east")
						for x:int in danger:
							ck(board.get_global_rect().grow(.1).encloses(Rect2(board.get_global_rect().position+board.cell_position(x),Vector2(cell,cell))),"C4 warning inside board")
						note("C4 actual warn tick=%d pattern index=%d cells=%s dir=%d"%[armed_tick,token.shown_gust_index,danger,int(board.sim.stage.gust_pattern[token.shown_gust_index].direction)])
					break
			if seen_warn and not active and not seen_release and b.sim.tick>armed_tick:
				seen_release=true
				note("C4 shown armed state cleared at tick=%d"%b.sim.tick)
	await frames()
	ck(not win or seen_warn and seen_release,"C4 actual warning and release state")
	var expected:="won" if win else "lost"
	ck(b.mode==BattleScreen.Mode.RESULT and b.sim.outcome==expected,"C5/6 actual battle outcome "+expected)
	if b.result_panel==null:return
	var panel:=b.result_panel;var title:Label=panel.title_label
	var exp:=("VICTORY" if lang=="en" else "THẮNG") if win else ("DEFEAT" if lang=="en" else "THUA")
	ck(String(title.tr(title.text))==exp and title.get_total_character_count()==exp.length(),"C5/6 shaped result title")
	visible_geometry(title,app._host,"C5/6 title")
	visible_geometry(panel.replay_button,app._host,"C5/6 replay",true)
	visible_geometry(panel.formation_button,app._host,"C5/6 formation",true)
	visible_geometry(panel.list_button,app._host,"C5/6 return",true)
	for line:Label in panel.rows:visible_geometry(line,app._host,"C5/6 contribution")
	note("C5/6 %s tick=%d result='%s' shaped='%s'"%[expected,b.sim.tick,texts(panel),title.tr(title.text)])
	if win:
		ck(app.player.state.rice==before_rice+1440 and app.player.state.stone==before_stone+10,"C5 actual reward 1440+10")
		panel.list_button.pressed.emit();await frames()
		ck(app.screen_name=="reward","C5 actual result to reward")
		if app.screen_name=="reward":
			app.screen.finish_reveal();await frames()
			var gt:=texts(app.screen)
			ck(Player.group(1440) in gt and ("10 forge stones" if lang=="en" else "10 đá rèn") in gt,"C5 actual shown reward")
			visible_geometry(app.screen.home_button,app._host,"C5 home CTA",true)
			note("C5 reward='"+gt+"'")
	else:
		ck(app.player.state.rice==before_rice and app.player.state.stone==before_stone and app.player.state.claimed==66,"C6 loss no payout")
		panel.formation_button.pressed.emit();await frames()
		ck(b.mode==BattleScreen.Mode.SETUP,"C6 return formation actual")
		visible_geometry(b.start_button,app._host,"C6 retry start",true)

func _run() -> void:
	if GameData.stage_count()<67:printerr("Stage67 not authored");quit(2);return
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang:String in ["vi","en"]:
			current="%s %s"%[dims,lang];root.size=dims
			ck(OdLocale.change(lang)==OK,"locale set")
			var locked_dir:=scratch.path_join(current.replace(" ","")+"-locked")
			write_wind_fixture(locked_dir,66);await mount(locked_dir)
			app.go("map",{"stage":67});await frames()
			ck(tab(app.screen,9).disabled and app.screen.selected==66,"C1 67 locked with 65 cleared")
			var win_dir:=scratch.path_join(current.replace(" ","")+"-win")
			write_wind_fixture(win_dir,67);await mount(win_dir)
			await audit_wind(lang,true)
			var lose_dir:=scratch.path_join(current.replace(" ","")+"-lose")
			write_wind_fixture(lose_dir,67,true);await mount(lose_dir)
			await audit_wind(lang,false)
	if is_instance_valid(app):app.free()
	await frames(24)
	print("ZN67 UI %d/%d checks, failures=%d observations=%d HEADLESS ONLY"%[ck_n-fail_n,ck_n,fail_n,notes])
	quit(0 if fail_n==0 else 1)
