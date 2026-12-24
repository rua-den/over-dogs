extends "../../zu/ui-audit/probe64.gd"
## Actual native authored stage68/69 UI route. No graphics output, no human/FPS proof.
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
	st.formation.assign([16,18,17,26,28] if n==68 else [25,26,27,28,29])
	st.speed=4
	assert(SaveStore.new(dir).save_state(st)==OK)

func audit_new(n:int, lang:String) -> void:
	app.go("map",{"stage":n})
	await frames()
	var screen:Control=app.screen
	var expect_name: String = ("Lagoon" if lang=="en" else "Đầm phá") if n==68 else ("Lighthouse" if lang=="en" else "Hải đăng")
	var info:=texts(screen._info)
	var expect_rice := 100+20*n
	ck(screen.selected==n and not screen.stage_buttons[n].disabled,"C1 selected actual stage")
	ck(expect_name in info and Player.group(expect_rice) in info and ("10 stones" if lang=="en" else "10 đá") in info,"C1 actual name/preview: "+info)
	if GameData.stage_count()==69:
		ck(screen.stage_buttons[69].size.is_equal_approx(Vector2(96,96)) and ("Boss 69" if lang=="en" else "Trùm 69") in texts(screen.stage_buttons[69]),"C1 exact boss label+96px")
	else:
		ck(not screen.stage_buttons.has(69),"C1 no fake69 in sample")
	ck(screen.stage_buttons[68].size.is_equal_approx(Vector2(58,58)),"C1 hold stage not mislabeled boss")
	ck(n==69 or not screen.stage_buttons.has(69) or screen.stage_buttons[69].disabled,"C1 future boss locked before68")
	ck(not screen.stage_buttons.has(70),"C1 no fake stage70")
	visible_geometry(screen.fight_button,app._host,"C1 fight CTA",true)
	note("C1 %d CTA actual=%s host=%s"%( [n,screen.fight_button.get_global_rect(),app._host.get_global_rect()]))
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
	ck((("Hold 2/3" in b._text_label.text or "hold 2/3" in b._text_label.text) if lang=="en" else "Giữ 2/3" in b._text_label.text) if n==68 else (("Wind" in b._text_label.text or "wind" in b._text_label.text) if lang=="en" else "Gió" in b._text_label.text),"C3 localized real setup rule")
	var rr:=maxf(2.5,minf(s*.09,(s*.5-24.0)/1.2))
	var top:=.18*s-rr
	var bottom:=.18*s+rr
	var left:=.5*s-1.2*rr
	var right:=.5*s+1.2*rr
	ck(top>=0.0 and bottom<=s-15.0 and left>=2*maxf(5.,s*.09)+3. and right<=s-24.0+.001,"C3 marker geometry away from HP and status with 2px nominal margin")
	ck(board._terrain_marks.get_index()>board._units_layer.get_index() and board._terrain_marks.get_index()<board._fx_layer.get_index(),"C3 static marker layer")
	note("C3 %d marker x=%f..%f y=%f..%f/HP strip %f right status start %f (source geometry, not screenshot)"%[n,left,right,top,bottom,s-15.0,s-22.0])
	var expected_pattern:Array=[{"row":2,"direction":1},{"row":3,"direction":-1}] if n==68 else [{"row":3,"direction":1},{"row":4,"direction":-1}]
	ck(board.sim.stage.gust_pattern==expected_pattern,"C3 exact row/direction pairs")
	for row:Dictionary in expected_pattern:
		for c:int in range(int(row.row)*5,int(row.row)*5+5):
			visible_geometry(board.cell_buttons[c],board,"C3 actual marker cell %d"%c)
	for u:DogUnit in board.sim.units:
		if u.roster_id!=("bo-ken-gio" if n==68 else "ca-duoi-mua-gio"):continue
		board.cell_buttons[u.cell].pressed.emit()
		await frames()
		visible_geometry(board.card,board,"C3 actual foe card")
		var card_text:=texts(board.card)
		var expected_foe:=("Gust beetle" if lang=="en" else "Bọ Kèn Gió") if n==68 else ("Monsoon ray" if lang=="en" else "Cá Đuối Mùa Gió")
		ck(expected_foe in card_text,"C3 localized foe name")
		note("C3 actual foe card='%s'"%card_text)
		break
	b.start_button.pressed.emit();b.speed_buttons[4].pressed.emit();b.skip_intro()
	await frames()
	visible_geometry(b.pause_button,app._host,"C4 pause",true)
	if n==68:
		ck(b.sim.stakes.size()==3,"C4 actual three stake cells")
		note("C4 actual stakes=%s status='%s'"%[b.sim.stakes,b._clock_label.text])
	var warned:Array[int]=[]
	for i:int in 8400:
		if b.mode==BattleScreen.Mode.RESULT:break
		b._process(.125)
		for token in board.tokens:
			if token.shown_hp>0 and token.shown_gust_index>=0:
				var ix:int=token.shown_gust_index
				if ix in warned:continue
				var row:int=int(expected_pattern[ix].row)
				var expect_cells:Array[int]=[]
				for c:int in range(row*5,row*5+5):expect_cells.append(c)
				var real_cells:=board.danger_cells()
				ck(real_cells==expect_cells,"C4 actual armed warning row matches exact cells")
				for c:int in real_cells:
					ck(board.get_global_rect().grow(.1).encloses(Rect2(board.get_global_rect().position+board.cell_position(c),Vector2(s,s))),"C4 warning in board bounds")
				note("C4 %d actual warn tick=%d index=%d row_cells=%s direction=%d"%( [n,b.sim.tick,ix,real_cells,int(expected_pattern[ix].direction)]))
				warned.append(ix)
	await frames()
	ck(warned.has(0) and warned.has(1),"C4 both actual pattern directions seen")
	ck(b.mode==BattleScreen.Mode.RESULT and b.sim.outcome=="won","C5 actual authored fight victory")
	if n==68:ck(b.sim.hold_ms[0]==DogBattle.HOLD_MS and b.sim.reason=="hold-target","C4 hold timer complete")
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
	if GameData.stage_count() not in [68,69]:printerr("Expected frozen 68/69-stage candidate");quit(2);return
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang:String in ["vi","en"]:
			root.size=dims;ck(OdLocale.change(lang)==OK,"locale set")
			for n:int in range(68,GameData.stage_count()+1):
				current="%s %s stage%d"%[dims,lang,n]
				var dir:=scratch.path_join(current.replace(" ",""))
				write_route_fixture(dir,n);await mount(dir)
				await audit_new(n,lang)
	if is_instance_valid(app):app.free()
	await frames(24)
	print("ZN through %d UI %d/%d checks, failures=%d observations=%d HEADLESS ONLY"%[GameData.stage_count(),ck_n-fail_n,ck_n,fail_n,notes])
	quit(0 if fail_n==0 else 1)
