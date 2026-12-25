extends "../../zo/ui-audit/probe73.gd"
## Actual native deep-space pilot UI. Canonical-budget synthetic fixture, not human playtest.
const DEEP_FORM:Array[int]=[16,18,15,25,29]
const LAST_EPILOGUE:="epilogue:trai-dat-an-toan"

func deep_fixture(dir:String,target:int,weak:bool=false) -> void:
	orbit_fixture(dir,target,weak)

func split_geometry(b:BattleScreen,phase:String,cells:Array) -> void:
	var board:=b.board
	var s:float=board.cell_px
	var r:=maxf(3.0,minf(s*.10,s*.5-24.0))
	var centre:=Vector2(.5,.18)*s
	var extent:=maxf(r,r*.82+1.0)
	var x1:=centre.x-extent;var x2:=centre.x+extent
	var y1:=centre.y-extent;var y2:=centre.y+extent
	ck(y1>=0 and y2<=s-15 and x1>=2*maxf(5.,s*.09)+3 and x2<=s-22,phase+" split nominal glyph clear bottom/side badges")
	ck(board._terrain_marks.get_index()>board._units_layer.get_index() and board._terrain_marks.get_index()<board._fx_layer.get_index(),phase+" native marker layer")
	for c:int in cells:
		var rr:=Rect2(board.get_global_rect().position+board.cell_position(c)+centre-Vector2(extent,extent),Vector2(2*extent,2*extent))
		ck(board.get_global_rect().grow(.1).encloses(rr),phase+" actual candidate glyph inside board")
		if board.fighting:
			# Cell Buttons are intentionally hidden in auto-battle; use the
			# true layout rect, not input-control visibility, for live markers.
			var button:Button=board.cell_buttons[c]
			ck(not button.is_visible_in_tree() and board.get_global_rect().grow(1.).encloses(button.get_global_rect()),phase+" actual live cell rect and hidden input %d"%c)
		else:
			visible_geometry(board.cell_buttons[c],board,phase+" actual setup candidate cell %d"%c)
	note("%s cell=%f r=%f nominal x=%f..%f y=%f..%f rightstatus=%f HP=%f cells=%s"%[phase,s,r,x1,x2,y1,y2,s-22.,s-15.,cells])

func setup_map(n:int,lang:String,replay:bool=false) -> void:
	app.go("map",{"stage":n});await frames()
	var s:Control=app.screen;var chapter:=tab(s,12)
	ck(chapter!=null and not chapter.disabled and s.selected==n,"C1 actual deep-space stage")
	ck(chapter.text==("Deep space" if lang=="en" else "Không gian sâu"),"C1 12th chapter locale")
	ck(s.chapter_scroll.get_global_rect().grow(1.).encloses(chapter.get_global_rect()),"C1 active tab actually scrolled")
	ck(s.stage_buttons[76].size.is_equal_approx(Vector2(58,58)) and not s.stage_buttons[76].disabled,"C1 ordinary76")
	if s.stage_buttons.has(77):ck(s.stage_buttons[77].size.is_equal_approx(Vector2(58,58)) and (n>=77 or replay or s.stage_buttons[77].disabled),"C1 ordinary77 proper lock")
	if s.stage_buttons.has(78):ck(s.stage_buttons[78].size.is_equal_approx(Vector2(96,96)) and ("Boss 78" if lang=="en" else "Trùm 78") in texts(s.stage_buttons[78]) and (n==78 or (replay and n==77) or s.stage_buttons[78].disabled),"C1 boss78 proper lock")
	ck(not s.stage_buttons.has(GameData.stage_count()+1),"C1 no fabricated future stage")
	var expected_rice:=100+20*n
	if replay:expected_rice=int(expected_rice*.3)
	var expected_stone:=3 if replay else 10
	var info:=texts(s._info)
	ck(OdLocale.text(str(GameData.stage(n).name)) in info and Player.group(expected_rice) in info and ("%d stones"%expected_stone if lang=="en" else "%d đá"%expected_stone) in info,"C1 actual localized preview")
	if replay:ck(("shards for" not in info) if lang=="en" else ("mảnh" not in info),"C1 replay no shards")
	visible_geometry(s.fight_button,app._host,"C1 full fight CTA",true)
	note("C1 %d replay=%s tab=%s scroll=%s info='%s' CTA=%s host=%s"%[n,replay,chapter.get_global_rect(),s.chapter_scroll.get_global_rect(),info,s.fight_button.get_global_rect(),app._host.get_global_rect()])

func battle76(lang:String,win:bool) -> void:
	await setup_map(76,lang)
	var s:Control=app.screen
	var before_rice:int=app.player.state.rice;var before_stone:int=app.player.state.stone
	var before_shards:Dictionary=app.player.state.shards.duplicate(true)
	s.fight_button.pressed.emit();await frames()
	var b:BattleScreen=app.battle
	ck(b!=null and b.stage.id==76,"C3 actual native setup")
	if b==null:return
	b.finish_loading();b.set_process(false);await frames()
	var board:=b.board
	visible_geometry(b.start_button,app._host,"C3 start",true)
	visible_geometry(b._text_label,app._host,"C3 split tip")
	ck(OdLocale.text("Bào tử: hình thoi đánh dấu ô sẽ tách; con mới chỉ xuất hiện nếu ô còn trống.") in b._text_label.text,"C3 split rule localized")
	var cells:Array=b.stage.split_rule.candidate_cells
	ck(cells==[11,13] and board.split_warning_cells()==cells and board.split_marker_cells()==cells and int(b.stage.split_rule.max_count)==1,"C3 exact stable markers")
	ck(board.danger_cells().is_empty(),"C3 split cells not damage classified")
	split_geometry(b,"C3 setup",cells)
	note("C3 setup cells=%s damage=%s rule='%s'"%[cells,board.danger_cells(),b._text_label.text])
	for u:DogUnit in board.sim.units:
		if u.roster_id!="bao-tu-sao":continue
		board.cell_buttons[u.cell].pressed.emit();await frames()
		visible_geometry(board.card,board,"C3 actual splitting foe card")
		ck(OdLocale.text("Bào Tử Sao") in texts(board.card),"C3 actual localized foe card")
		note("C3 actual foe card='%s'"%texts(board.card));break
	b.start_button.pressed.emit();b.speed_buttons[4].pressed.emit();b.skip_intro();await frames()
	visible_geometry(b.pause_button,app._host,"C4 pause",true)
	ck(board.split_warning_cells().is_empty() and board.split_marker_cells()==cells,"C4 inactive but hollow authored diamonds before actor warning")
	var saw_warn:=false;var saw_clear:=false;var warning_tick:=-1
	var shown_children:=0
	for i:int in 8400:
		if b.mode==BattleScreen.Mode.RESULT:break
		b._process(.125)
		var active:Array=board.split_warning_cells()
		if not active.is_empty() and not saw_warn:
			saw_warn=true;warning_tick=b.sim.tick
			ck(active==cells and board.split_marker_cells()==cells and board.danger_cells().is_empty(),"C4 actual fixed armed markers non-damage")
			split_geometry(b,"C4 live",cells)
			note("C4 actual warning tick=%d cells=%s damage=%s"%[warning_tick,active,board.danger_cells()])
		elif saw_warn and not saw_clear and active.is_empty() and b.sim.tick>warning_tick:
			saw_clear=true;ck(board.split_marker_cells().is_empty(),"C4 actual consumed diamonds gone");note("C4 actual markers clear tick=%d"%b.sim.tick)
		for t in board.tokens:
			if t.unit.roster_id=="bao-tu-con" and t.shown_hp>0:shown_children=maxi(shown_children,1)
	await frames()
	ck(not win or saw_warn and saw_clear and shown_children==1,"C4 actual warn/release/child token")
	ck(board.split_warning_cells().is_empty() and board.split_marker_cells().is_empty(),"C4 no terminal ghost split")
	var expected:="won" if win else "lost"
	ck(b.mode==BattleScreen.Mode.RESULT and b.sim.outcome==expected,"C5/C6 actual outcome "+expected)
	if b.result_panel==null:return
	var panel:=b.result_panel;var title:Label=panel.title_label
	var exp:=("VICTORY" if lang=="en" else "THẮNG") if win else ("DEFEAT" if lang=="en" else "THUA")
	ck(String(title.tr(title.text))==exp and title.get_total_character_count()==exp.length(),"C5/C6 shaped title")
	visible_geometry(title,app._host,"C5/C6 title")
	visible_geometry(panel.replay_button,app._host,"C5/C6 replay",true)
	visible_geometry(panel.formation_button,app._host,"C5/C6 formation",true)
	visible_geometry(panel.list_button,app._host,"C5/C6 return",true)
	for line:Label in panel.rows:visible_geometry(line,app._host,"C5/C6 contribution")
	note("C5/C6 actual %s tick=%d visible_children=%d result='%s' shaped=%s"%[expected,b.sim.tick,shown_children,texts(panel),title.tr(title.text)])
	if win:
		ck(app.player.state.rice==before_rice+1620 and app.player.state.stone==before_stone+10 and app.player.state.shards==before_shards,"C5 actual first reward no shards")
		panel.list_button.pressed.emit();await frames()
		ck(app.screen_name=="reward","C5 actual reward route")
		if app.screen_name=="reward":
			app.screen.finish_reveal();await frames()
			var got:=texts(app.screen)
			ck(Player.group(1620) in got and ("10 forge stones" if lang=="en" else "10 đá rèn") in got,"C5 actual shown reward")
			visible_geometry(app.screen.home_button,app._host,"C5 reward home",true)
			note("C5 reward='%s'"%got)
		await setup_map(76,lang,true)
	else:
		ck(app.player.state.rice==before_rice and app.player.state.stone==before_stone and app.player.state.shards==before_shards and app.player.state.claimed==75,"C6 no reward")
		panel.formation_button.pressed.emit();await frames()
		ck(b.mode==BattleScreen.Mode.SETUP,"C6 actual formation retry")
		visible_geometry(b.start_button,app._host,"C6 retry start",true)

func _run()->void:
	if GameData.stage_count()<76:printerr("Expected native76");quit(2);return
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang:String in ["vi","en"]:
			current="%s %s"%[dims,lang];root.size=dims
			ck(OdLocale.change(lang)==OK,"locale set")
			var locked:=scratch.path_join(current.replace(" ","")+"-locked")
			deep_fixture(locked,75);await mount(locked)
			app.go("map",{"stage":76});await frames()
			ck(tab(app.screen,12).disabled and app.screen.selected==75,"C1 stage76 locked after74")
			var wins:=scratch.path_join(current.replace(" ","")+"-win")
			deep_fixture(wins,76);await mount(wins)
			app.state.formation.assign(DEEP_FORM);await battle76(lang,true)
			var losses:=scratch.path_join(current.replace(" ","")+"-lose")
			deep_fixture(losses,76,true);await mount(losses)
			app.state.formation.assign(DEEP_FORM);await battle76(lang,false)
	if is_instance_valid(app):app.free()
	await frames(24)
	print("ZS76 UI %d/%d checks failures=%d observations=%d HEADLESS ONLY"%[ck_n-fail_n,ck_n,fail_n,notes])
	quit(0 if fail_n==0 else 1)
