extends "../../zu/ui-audit/probe64.gd"
## Native map/actual battle UI with both stage-70 shard focus cases.
const Pacing := preload("res://tools/balance/pacing.gd")
const WORLD_FORM:Array[int]=[16,18,17,26,28]

func world_fixture(dir:String, target:int, focus:String, weak:bool=false) -> void:
	var st:=SaveStore.default_state()
	var p:=Player.new(st.player,func()->String:return TODAY)
	p.claim_daily()
	for i:int in range(1,target):
		Pacing.spend(p,{})
		assert(p.claim_stage(i).ok)
		if i==60:p.see(EPILOGUE)
	Pacing.spend(p,{})
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.focus=focus
	p.state.imported=true
	p.state.sound=false
	if weak:
		for dog:Dictionary in p.state.dogs.values():
			dog.level=1;dog.star=1;dog.gear={}
		for k:String in GameData.SLOTS:p.state.slots[k]=0
	st.formation.assign(WORLD_FORM);st.speed=4
	assert(SaveStore.new(dir).save_state(st)==OK)

func shard_text(n:int, dog:String, lang:String) -> String:
	return "%d shards for %s"%[n,dog] if lang=="en" else "%d mảnh %s"%[n,dog]

func receipt_shards(r:Dictionary, focus:String) -> bool:
	return r.get("shards",{})==({"vang":25} if focus=="vang" else {"muc":10,"vang":15})

func marker_bounds(b:BattleScreen, token:Control, title:String) -> void:
	var board:=b.board
	var s:float=board.cell_px
	var half:=maxf(3.0,minf(s*.13,s*.5-24.0))
	var h:=clampf(s*.095,4.,8.)
	var left:=.5*s-half;var right:=.5*s+half
	var y1:=.18*s-h;var y2:=.18*s+h
	ck(y1>=0 and y2<=s-15 and left>=2*maxf(5.,s*.09)+3 and right<=s-24+.001,title+" marker nominal icon geometry")
	ck(board._terrain_marks.get_index()>board._units_layer.get_index() and board._terrain_marks.get_index()<board._fx_layer.get_index(),title+" marker layer")
	var rect:=Rect2(board.get_global_rect().position+token.position+Vector2(left,y1),Vector2(2*half,2*h))
	ck(board.get_global_rect().grow(1.).encloses(rect),title+" actual token-relative marker inside board")
	note("%s cell=%f marker local x=%f..%f y=%f..%f right_status=%f HP=%f actual_rect=%s"%[title,s,left,right,y1,y2,s-22.,s-15.,rect])

func audit70(lang:String,focus:String) -> void:
	app.go("map",{"stage":70});await frames()
	var screen:Control=app.screen
	var chapter:=tab(screen,10)
	ck(chapter!=null and not chapter.disabled and screen.selected==70,"C1 chapter10 open at clear69")
	ck(chapter.text==("World relay" if lang=="en" else "Mạng tiếp sức thế giới"),"C1 localized chapter label")
	ck(screen.stage_buttons[70].size.is_equal_approx(Vector2(58,58)) and not screen.stage_buttons[70].disabled,"C1 ordinary normal marker despite modulo70")
	ck(not screen.stage_buttons.has(71) or screen.stage_buttons[71].disabled,"C1 future locked")
	ck(not screen.stage_buttons.has(GameData.stage_count()+1),"C1 no fake map")
	var info:=texts(screen._info)
	ck(("Transit Harbor" if lang=="en" else "Cảng trung chuyển") in info and Player.group(1500) in info and ("10 stones" if lang=="en" else "10 đá") in info,"C1 localized receipt preview")
	if focus=="vang":
		ck(shard_text(25,"Vàng",lang) in info and shard_text(10,"Vàng",lang) not in info and shard_text(15,"Vàng",lang) not in info,"C1 single aggregated 25 Vàng preview")
	else:
		ck(shard_text(10,"Mực",lang) in info and shard_text(15,"Vàng",lang) in info and shard_text(25,"Vàng",lang) not in info,"C1 two correct recipient previews")
	visible_geometry(screen.fight_button,app._host,"C1 fight CTA actual containment",true)
	note("C1 focus=%s info='%s' CTA=%s host=%s"%[focus,info,screen.fight_button.get_global_rect(),app._host.get_global_rect()])
	var before_rice:int=app.player.state.rice
	var before_stone:int=app.player.state.stone
	var before_shards:Dictionary=app.player.state.shards.duplicate(true)
	var before_bag:Dictionary=app.player.state.bag.duplicate(true)
	screen.fight_button.pressed.emit();await frames()
	var b:BattleScreen=app.battle
	ck(b!=null and b.stage.id==70,"C3 actual native setup stage70")
	if b==null:return
	b.finish_loading();b.set_process(false);await frames()
	var board:=b.board
	visible_geometry(b.start_button,app._host,"C3 start CTA",true)
	visible_geometry(b._text_label,app._host,"C3 mirror rule tip")
	ck(("Mirror" in b._text_label.text or "mirror" in b._text_label.text) if lang=="en" else "Giáp gương" in b._text_label.text,"C3 localized rule")
	var initial:int=int(b.stage.mirror_initial_side)
	var actor:String=String(b.stage.mirror_actor)
	var token:Control
	for candidate in board.tokens:
		if candidate.unit.roster_id==actor:
			token=candidate;break
	ck(token!=null and token.shown_mirror_side==initial and token.shown_mirror_pending==0,"C3 actual initial solid marker only")
	if token==null:return
	marker_bounds(b,token,"C3 initial")
	board.cell_buttons[token.unit.cell].pressed.emit()
	await frames()
	visible_geometry(board.card,board,"C3 native foe card")
	ck(("Mirror beetle" if lang=="en" else "Bọ Gương") in texts(board.card),"C3 actual foe card")
	note("C3 rule='%s' card='%s' initial=%d"%[b._text_label.text,texts(board.card),initial])
	b.start_button.pressed.emit();b.speed_buttons[4].pressed.emit();b.skip_intro();await frames()
	visible_geometry(b.pause_button,app._host,"C4 pause CTA",true)
	var saw_warn:=false;var saw_flip:=false;var before_side:=0;var pending_side:=0;var warning_tick:=-1
	for i:int in 8400:
		if b.mode==BattleScreen.Mode.RESULT:break
		b._process(.125)
		for t in board.tokens:
			if t.unit.roster_id!=actor or t.shown_hp<=0:continue
			if not saw_warn and t.shown_mirror_pending!=0:
				saw_warn=true
				before_side=t.shown_mirror_side;pending_side=t.shown_mirror_pending;warning_tick=b.sim.tick
				ck(before_side==initial and pending_side==-initial,"C4 actual pending opposite while current still initial")
				marker_bounds(b,t,"C4 live pending")
				note("C4 real shown warn tick=%d current=%d pending=%d"%[warning_tick,before_side,pending_side])
			elif saw_warn and not saw_flip and t.shown_mirror_side!=before_side and t.shown_mirror_pending==0:
				ck(t.shown_mirror_side==pending_side and b.sim.tick>warning_tick,"C4 actual flip exactly shown pending after warning")
				saw_flip=true
				marker_bounds(b,t,"C4 live flipped")
				note("C4 real shown flip tick=%d current=%d pending=%d"%[b.sim.tick,t.shown_mirror_side,t.shown_mirror_pending])
	await frames()
	ck(saw_warn and saw_flip,"C4 actual warn and flip observed")
	ck(b.mode==BattleScreen.Mode.RESULT and b.sim.outcome=="won","C5 actual victory")
	if b.result_panel==null:return
	var panel:=b.result_panel;var title:Label=panel.title_label
	var exp:="VICTORY" if lang=="en" else "THẮNG"
	ck(String(title.tr(title.text))==exp and title.get_total_character_count()==exp.length(),"C5 shaped result title")
	visible_geometry(title,app._host,"C5 title")
	visible_geometry(panel.replay_button,app._host,"C5 replay",true)
	visible_geometry(panel.formation_button,app._host,"C5 formation",true)
	visible_geometry(panel.list_button,app._host,"C5 return",true)
	for line:Label in panel.rows:visible_geometry(line,app._host,"C5 contribution")
	var delta_vang:=int(app.player.state.shards.get("vang",0))-int(before_shards.get("vang",0))
	var delta_muc:=int(app.player.state.shards.get("muc",0))-int(before_shards.get("muc",0))
	ck(app.player.state.rice==before_rice+1500 and app.player.state.stone==before_stone+10 and app.player.state.bag==before_bag,"C5 actual money/no gear")
	ck(delta_vang==(25 if focus=="vang" else 15) and delta_muc==(0 if focus=="vang" else 10),"C5 exact actual shard deltas")
	note("C5 actual outcome tick=%d +Vàng=%d +Mực=%d shaped='%s'"%[b.sim.tick,delta_vang,delta_muc,title.tr(title.text)])
	panel.list_button.pressed.emit();await frames()
	ck(app.screen_name=="reward","C5 true reward screen")
	if app.screen_name=="reward":
		var s:Control=app.screen
		s.finish_reveal();await frames()
		var r:Dictionary=s.results[0].reward
		ck(receipt_shards(r,focus) and r.rice==1500 and r.stone==10,"C5 actual reward receipt exact")
		var got:=texts(s)
		ck(Player.group(1500) in got and ("10 forge stones" if lang=="en" else "10 đá rèn") in got,"C5 visible rice/stone reward")
		ck(shard_text(25,"Vàng",lang) in got if focus=="vang" else shard_text(10,"Mực",lang) in got and shard_text(15,"Vàng",lang) in got,"C5 actual visible shard counts")
		visible_geometry(s.home_button,app._host,"C5 reward home CTA",true)
		note("C5 actual visible rewards='%s' receipt=%s"%[got,r])
	app.go("map",{"stage":70});await frames()
	var replay:Control=app.screen
	var t:=texts(replay._info)
	ck("450" in t and ("3 stones" if lang=="en" else "3 đá") in t,"C1 replay preview 450/3")
	ck(shard_text(25,"Vàng",lang) not in t and shard_text(10,"Mực",lang) not in t and shard_text(15,"Vàng",lang) not in t,"C1 replay preview no shards")
	visible_geometry(replay.fight_button,app._host,"C1 replay CTA actual containment",true)
	note("C1 replay preview='%s' CTA=%s host=%s"%[t,replay.fight_button.get_global_rect(),app._host.get_global_rect()])

func _run() -> void:
	if GameData.stage_count()<70:printerr("Stage70 not authored");quit(2);return
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang:String in ["vi","en"]:
			current="%s %s"%[dims,lang];root.size=dims
			ck(OdLocale.change(lang)==OK,"locale set")
			var locked:=scratch.path_join(current.replace(" ","")+"-locked")
			world_fixture(locked,69,"muc");await mount(locked)
			app.go("map",{"stage":70});await frames()
			ck(tab(app.screen,10).disabled and app.screen.selected==69,"C1 70 locked at clear68")
			for focus:String in ["muc","vang"]:
				current="%s %s focus=%s"%[dims,lang,focus]
				var dir:=scratch.path_join(current.replace(" ",""))
				world_fixture(dir,70,focus);await mount(dir)
				await audit70(lang,focus)
	if is_instance_valid(app):app.free()
	await frames(24)
	print("ZW70 UI %d/%d checks, failures=%d observations=%d HEADLESS ONLY"%[ck_n-fail_n,ck_n,fail_n,notes])
	quit(0 if fail_n==0 else 1)
