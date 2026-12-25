extends "../../zu/ui-audit/probe64.gd"
## Exact native orbital magnet UI, isolated synthetic canonical-budget fixtures.
const Pacing := preload("res://tools/balance/pacing.gd")
const ORBIT_FORM:Array[int]=[22,16,18,25,29]

func orbit_fixture(dir:String,target:int,weak:bool=false) -> void:
	var st:=SaveStore.default_state()
	var p:=Player.new(st.player,func()->String:return TODAY)
	p.claim_daily()
	for i:int in range(1,target):
		Pacing.spend(p,{})
		assert(p.claim_stage(i).ok)
		if i==60:p.see(EPILOGUE)
	Pacing.spend(p,{})
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.imported=true;p.state.sound=false
	if weak:
		for dog:Dictionary in p.state.dogs.values():
			dog.level=1;dog.star=1;dog.gear={}
		for k:String in GameData.SLOTS:p.state.slots[k]=0
	st.formation.assign(ORBIT_FORM);st.speed=4
	assert(SaveStore.new(dir).save_state(st)==OK)

func expected_zone(anchor:int,radius:int) -> Array[int]:
	var out:Array[int]=[]
	for c:int in 30:
		@warning_ignore("integer_division")
		var d:=absi(c%5-anchor%5)+absi(c/5-anchor/5)
		if d>0 and d<=radius:out.append(c)
	return out

func cardinal_cells(anchor:int,radius:int) -> Array[int]:
	var out:Array[int]=[]
	for v:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var outer:=anchor
		for n:int in range(1,radius+1):
			var x:=anchor%5+v.x*n
			@warning_ignore("integer_division")
			var y:=anchor/5+v.y*n
			if x>=0 and x<5 and y>=0 and y<6:outer=y*5+x
		if outer!=anchor:out.append(outer)
	return out

func magnet_geometry(b:BattleScreen, phase:String) -> void:
	var board:=b.board
	var s:float=board.cell_px
	var r:=maxf(3.0,minf(s*.10,s*.5-24.0))
	var centre:=Vector2(.5,.18)*s
	var half:=r*1.08
	var x1:=centre.x-half;var x2:=centre.x+half
	var y1:=centre.y-half;var y2:=centre.y+half
	ck(y1>=0 and y2<=s-15 and x1>=2*maxf(5.,s*.09)+3 and x2<=s-22,phase+" ring/arrow nominal bounds clear bottom bars and side badges")
	ck(board._terrain_marks.get_index()>board._units_layer.get_index() and board._terrain_marks.get_index()<board._fx_layer.get_index(),phase+" native glyph layer")
	var anchor:int=int(b.stage.magnet_anchor)
	var corners:=cardinal_cells(anchor,int(b.stage.magnet_radius))
	var ring_rect:=Rect2(board.get_global_rect().position+board.cell_position(anchor)+centre-Vector2(half,half),Vector2(2*half,2*half))
	ck(board.get_global_rect().grow(.1).encloses(ring_rect),phase+" actual anchor ring geometry inside board")
	for c:int in corners:
		var rr:=Rect2(board.get_global_rect().position+board.cell_position(c)+centre-Vector2(r,r),Vector2(2*r,2*r))
		ck(board.get_global_rect().grow(.1).encloses(rr),phase+" actual cardinal glyph in board")
	note("%s cell=%f r=%f ring nominal x=%f..%f y=%f..%f rightstatus=%f HP=%f anchor=%d cardinal=%s marker=%s"%[phase,s,r,x1,x2,y1,y2,s-22.,s-15.,anchor,corners,ring_rect])

func audit73(lang:String,win:bool) -> void:
	app.go("map",{"stage":73});await frames()
	var screen:Control=app.screen;var chapter:=tab(screen,11)
	ck(chapter!=null and not chapter.disabled and screen.selected==73,"C1 actual stage73 unlocked after72")
	ck(chapter.text==("Orbital defense" if lang=="en" else "Phòng tuyến quỹ đạo"),"C1 localized 11th tab title")
	ck(screen.chapter_scroll.get_global_rect().grow(1.).encloses(chapter.get_global_rect()),"C1 active 11th chapter tab actually scrolled into viewport")
	ck(screen.stage_buttons[73].size.is_equal_approx(Vector2(58,58)) and not screen.stage_buttons[73].disabled,"C1 ordinary stage73")
	ck(not screen.stage_buttons.has(74) or screen.stage_buttons[74].disabled,"C1 no early74 unlock")
	ck(not screen.stage_buttons.has(GameData.stage_count()+1),"C1 no fake stage")
	var info:=texts(screen._info)
	ck(("Launch pad" if lang=="en" else "Bệ phóng") in info and Player.group(1560) in info and ("10 stones" if lang=="en" else "10 đá") in info,"C1 actual localized preview")
	visible_geometry(screen.fight_button,app._host,"C1 fight CTA full bounds",true)
	note("C1 active tab=%s scroll=%s info='%s' CTA=%s host=%s"%[chapter.get_global_rect(),screen.chapter_scroll.get_global_rect(),info,screen.fight_button.get_global_rect(),app._host.get_global_rect()])
	var before_rice:int=app.player.state.rice;var before_stone:int=app.player.state.stone
	var before_shards:Dictionary=app.player.state.shards.duplicate(true)
	screen.fight_button.pressed.emit();await frames()
	var b:BattleScreen=app.battle
	ck(b!=null and b.stage.id==73,"C3 actual map to setup73")
	if b==null:return
	b.finish_loading();b.set_process(false);await frames()
	var board:=b.board
	visible_geometry(b.start_button,app._host,"C3 start CTA",true)
	visible_geometry(b._text_label,app._host,"C3 magnet tip")
	ck(("Magnetic field" if lang=="en" else "Từ trường") in b._text_label.text,"C3 localized rule")
	var anchor:=int(b.stage.magnet_anchor);var radius:=int(b.stage.magnet_radius)
	var zone:=expected_zone(anchor,radius)
	ck(anchor==12 and radius==2 and board.magnet_warning_cells()==zone,"C3 fixed footprint exact setup cells")
	ck(board.danger_cells().is_empty(),"C3 footprint is not classified as damage danger")
	magnet_geometry(b,"C3 setup")
	for c:int in zone:visible_geometry(board.cell_buttons[c],board,"C3 actual footprint cell %d"%c)
	note("C3 setup zone=%s damage_danger=%s tip='%s'"%[zone,board.danger_cells(),b._text_label.text])
	for u:DogUnit in board.sim.units:
		if u.roster_id!="bo-tu":continue
		board.cell_buttons[u.cell].pressed.emit();await frames()
		visible_geometry(board.card,board,"C3 real foe card")
		ck(("Magnet beetle" if lang=="en" else "Bọ Từ") in texts(board.card),"C3 localized actual foe card")
		note("C3 foe card='%s'"%texts(board.card));break
	b.start_button.pressed.emit();b.speed_buttons[4].pressed.emit();b.skip_intro();await frames()
	visible_geometry(b.pause_button,app._host,"C4 pause CTA",true)
	ck(board.magnet_warning_cells().is_empty(),"C4 before warning footprint not active")
	var saw_warn:=false;var saw_release:=false;var warning_tick:=-1
	for i:int in 8400:
		if b.mode==BattleScreen.Mode.RESULT:break
		b._process(.125)
		if not win:continue
		var armed:=false
		for t in board.tokens:
			if t.shown_hp>0 and t.shown_magnet_armed:
				armed=true;break
		if armed and not saw_warn:
			saw_warn=true;warning_tick=b.sim.tick
			ck(board.magnet_warning_cells()==zone and board.danger_cells().is_empty(),"C4 actual armed footprint exact and non-damaging")
			magnet_geometry(b,"C4 live warning")
			note("C4 real shown warning tick=%d footprint=%s damage_danger=%s"%[warning_tick,board.magnet_warning_cells(),board.danger_cells()])
		elif saw_warn and not armed and not saw_release and b.sim.tick>warning_tick:
			saw_release=true
			ck(board.magnet_warning_cells().is_empty(),"C4 shown release footprint clears")
			note("C4 real shown clear tick=%d footprint=%s"%[b.sim.tick,board.magnet_warning_cells()])
	await frames()
	ck(not win or saw_warn and saw_release,"C4 actual warning and release state")
	var expected:="won" if win else "lost"
	ck(b.mode==BattleScreen.Mode.RESULT and b.sim.outcome==expected,"C5/6 real outcome "+expected)
	if b.result_panel==null:return
	var panel:=b.result_panel;var title:Label=panel.title_label
	var exp:=("VICTORY" if lang=="en" else "THẮNG") if win else ("DEFEAT" if lang=="en" else "THUA")
	ck(String(title.tr(title.text))==exp and title.get_total_character_count()==exp.length(),"C5/6 actual shaped title")
	visible_geometry(title,app._host,"C5/6 title")
	visible_geometry(panel.replay_button,app._host,"C5/6 replay",true)
	visible_geometry(panel.formation_button,app._host,"C5/6 formation",true)
	visible_geometry(panel.list_button,app._host,"C5/6 return",true)
	for line:Label in panel.rows:visible_geometry(line,app._host,"C5/6 contribution")
	note("C5/6 actual %s tick=%d result='%s' shaped=%s"%[expected,b.sim.tick,texts(panel),title.tr(title.text)])
	if win:
		ck(app.player.state.rice==before_rice+1560 and app.player.state.stone==before_stone+10 and app.player.state.shards==before_shards,"C5 actual reward no shards")
		panel.list_button.pressed.emit();await frames()
		ck(app.screen_name=="reward","C5 actual reward panel")
		if app.screen_name=="reward":
			app.screen.finish_reveal();await frames()
			var got:=texts(app.screen)
			ck(Player.group(1560) in got and ("10 forge stones" if lang=="en" else "10 đá rèn") in got,"C5 shown reward")
			visible_geometry(app.screen.home_button,app._host,"C5 reward home CTA",true)
			note("C5 visible reward='%s'"%got)
		app.go("map",{"stage":73});await frames()
		var rep:Control=app.screen
		var preview:=texts(rep._info)
		ck("468" in preview and ("3 stones" if lang=="en" else "3 đá") in preview,"C1 replay preview actual 468/3")
		ck(("shards for" not in preview) if lang=="en" else ("mảnh" not in preview),"C1 replay preview no shards")
		visible_geometry(rep.fight_button,app._host,"C1 replay CTA full bounds",true)
		note("C1 replay preview='%s' CTA=%s"%( [preview,rep.fight_button.get_global_rect()]))
	else:
		ck(app.player.state.rice==before_rice and app.player.state.stone==before_stone and app.player.state.shards==before_shards and app.player.state.claimed==72,"C6 actual loss no payout")
		panel.formation_button.pressed.emit();await frames()
		ck(b.mode==BattleScreen.Mode.SETUP,"C6 actual formation retry")
		visible_geometry(b.start_button,app._host,"C6 retry start",true)

func _run() -> void:
	if GameData.stage_count()<73:printerr("Stage73 not authored");quit(2);return
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang:String in ["vi","en"]:
			current="%s %s"%[dims,lang];root.size=dims
			ck(OdLocale.change(lang)==OK,"locale set")
			var locked:=scratch.path_join(current.replace(" ","")+"-locked")
			orbit_fixture(locked,72);await mount(locked)
			app.go("map",{"stage":73});await frames()
			ck(tab(app.screen,11).disabled and app.screen.selected==72,"C1 73 locked at clear71")
			var win_dir:=scratch.path_join(current.replace(" ","")+"-win")
			orbit_fixture(win_dir,73);await mount(win_dir);await audit73(lang,true)
			var lose_dir:=scratch.path_join(current.replace(" ","")+"-lose")
			orbit_fixture(lose_dir,73,true);await mount(lose_dir);await audit73(lang,false)
	if is_instance_valid(app):app.free()
	await frames(24)
	print("ZO73 UI %d/%d checks failures=%d observations=%d HEADLESS ONLY"%[ck_n-fail_n,ck_n,fail_n,notes])
	quit(0 if fail_n==0 else 1)
