extends SceneTree
## Actual native marker geometry, prior and final Reward CTA route. No game-rule changes.
const MAIN:=preload("res://ui/main.tscn")
const Board:=preload("res://ui/board.gd")
const Battle:=preload("res://ui/battle_screen.gd")
const TODAY:="2026-12-27"
const FORM:Array[int]=[22,16,18,25,29]
const M90_STORY:="epilogue:bua-com-chung"
var checks:=0
var fails:=0

func _initialize()->void:
	run.call_deferred()
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL patch023 ",label)
	return ok
func frames(n:int=5)->void:
	for i in n:await process_frame

func seed_fixture(path:String)->bool:
	var src:=ProjectSettings.globalize_path("res://").path_join("../docs/plans/evidence/frontiers/0/save.json")
	if not ck(FileAccess.get_sha256(src)=="95a7886c4e28f3aca325575b1271bf5a92506a4848f0bf099073cefd3b67b916","exact original M86 fixture SHA"):return false
	DirAccess.make_dir_recursive_absolute(path)
	if not ck(DirAccess.copy_absolute(src,path.path_join(SaveStore.MAIN))==OK,"actual old save copied"):return false
	var store:=SaveStore.new(path)
	var world:=store.load_state()
	var p:=Player.new(world.player,func()->String:return TODAY)
	if not ck(p.state.claimed==86 and p.max_open_stage()==87 and p.owns_dom(),"actual old V5 already-read profile"):return false
	for n:int in [87,88]:
		var b:=DogBattle.create(Progression.stage_for_battle(n),FORM,p.restoration_squad(n,p.state.team),Progression.foe_pm(n))
		if not ck(b!=null and b.run().outcome=="won" and p.claim_stage(n,b).ok,"actual native setup seed clear"+str(n)):return false
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.sound=false
	world.formation=FORM.duplicate()
	world.speed=4
	ck(FileAccess.get_sha256(src)=="95a7886c4e28f3aca325575b1271bf5a92506a4848f0bf099073cefd3b67b916","source profile untouched")
	return ck(store.save_state(world)==OK,"save actual M88 through canonical native proof")

func check_stake_access(view:Board,sim:DogBattle,label:String)->void:
	for i:int in sim.stakes.size():
		var st:Dictionary=sim.stakes[i]
		var c:int=st.cell
		var actual_kind:=view._stake_glyph_kind(st)
		var access_state:String={"neutral":"Cọc trống","ally":"Đàn giữ","foe":"Quái giữ","contested":"Cọc tranh chấp"}[actual_kind]
		var access_label:=OdLocale.text("Cọc %s: %s",[OdLocale.text(["Trái","Giữa","Phải"][i]),OdLocale.text(access_state)])
		ck(view.cell_buttons[c].accessibility_name==access_label,label)

func marker_test(p:Player,dims:Vector2i)->void:
	root.size=dims
	await frames()
	for n:int in [4,49,84]:
		var stage:=Progression.stage_for_battle(n)
		if not ck(stage.goal=="hold","actual classic hold stage %d"%n):continue
		var squad:=p.squad_for_stage(n)
		var formation:Array[int]=[]
		for c:int in FORM+range(15,30):
			if c not in stage.get("blocked_cells",[]) and c not in formation:formation.append(c)
			if formation.size()==squad.size():break
		var b:=DogBattle.create(stage,formation,squad,Progression.foe_pm(n))
		if not ck(b!=null,"actual Board fixture"):continue
		var view:=Board.new()
		root.add_child(view)
		view.size=Vector2(dims.x-16,maxf(240,dims.y-160))
		for fight:bool in [false,true]:
			view.show_sim(b,fight)
			await frames(2)
			if fight:
				# Match BattleScreen.step_sim order: real DogBattle.step then Board.begin_tick.
				# Assert immediately, before Board.advance or a new frame (pause may freeze it).
				for _tick:int in 24:
					b.step()
					view.begin_tick()
					check_stake_access(view,b,"actual begin_tick immediately refreshes accessible ownership")
				ck(b.tick>0 and b.stakes.any(func(mark:Dictionary)->bool:return mark.owner!=null or mark.contested),"actual classic hold tick yields at least one live owned/contested stake")
			check_stake_access(view,b,"actual stake accessibility reflects state and lane")
			for index:int in b.stakes.size():
				var st:Dictionary=b.stakes[index]
				var c:int=st.cell
				var cell:=Rect2(view.cell_position(c),Vector2.ONE*view.cell_px)
				var marker:Rect2=view._stake_glyph_rect(c)
				var top_middle:=Rect2(cell.position+Vector2(cell.size.x*.25,0),Vector2(cell.size.x*.5,cell.size.y*.30))
				var bar:=Rect2(cell.position+Vector2(cell.size.x*.08,cell.size.y-15),Vector2(cell.size.x*.84,14))
				ck(cell.encloses(marker) and top_middle.encloses(marker),"glyph inside upper middle cell, not central sprite corners")
				ck(not marker.intersects(bar) and marker.size.x>=7 and marker.size.y>=7,"glyph outside HP/ATB and discernible")
				for own in [null,"ally","foe"]:
					var state:=st.duplicate()
					state.owner=own
					state.contested=false
					var want:="neutral" if own==null else ("ally" if own=="ally" else "foe")
					ck(view._stake_glyph_kind(state)==want,"shape-only ownership state")
					state.contested=true
					ck(view._stake_glyph_kind(state)=="contested","contested shape trumps owner")
		view.queue_free()
		await frames(2)

func actual_win(app:Control,n:int)->bool:
	if app.screen_name!="battle":app.open_stage(n)
	await frames()
	var b:Battle=app.battle
	if not ck(b!=null and b.stage.id==n and b.start_button!=null and not b.start_button.disabled,"actual main opens legal setup"+str(n)):return false
	b.set_process(false)
	b.start_button.pressed.emit()
	for click_index in 3:
		if b.speed == 4: break
		b.speed_button.pressed.emit()
	b.skip_intro()
	for i in 4000:
		if b.mode==Battle.Mode.RESULT:break
		b._process(.125)
	if not ck(b.mode==Battle.Mode.RESULT and b.sim.outcome=="won" and b.sim.supply_receipt_consumed(),"natural actual result and used proof"+str(n)):return false
	app.show_pending_rewards()
	await frames()
	return ck(app.screen_name=="reward" and app.screen.primary_button!=null,"actual settled receipt opens")

func route(lang:String,dims:Vector2i)->void:
	root.size=dims
	OdLocale.preference_path="user://p023_locale_%s_%d.cfg"%[lang,OS.get_process_id()]
	OdLocale.change(lang)
	var path:="user://p023_ux_%s_%d_%d"%[lang,OS.get_process_id(),Time.get_unix_time_from_system()*1000000.0]
	if not seed_fixture(path):return
	var app:Control=MAIN.instantiate()
	app.save_directory=path
	app.bench_enabled=false
	app.playtest_enabled=false
	app.today=func()->String:return TODAY
	root.add_child(app)
	await frames(10)
	ck(app.player.state.claimed==88,"mounted saved genuine progression")
	await marker_test(app.player,dims)
	if not await actual_win(app,89):app.queue_free();return
	ck(app.player.state.claimed==89,"non-final actual receipt")
	var nonfinal:Button=app.screen.primary_button
	var want:=OdLocale.text("Xếp cún · Màn %d",90) if Battle.has_campaign_setup_tip(Progression.stage_for_battle(90)) else OdLocale.text("Đi tiếp")
	ck(nonfinal.text==want,"prior next action label unchanged")
	nonfinal.pressed.emit()
	await frames()
	if app.screen_name=="map":
		ck(app.screen.selected==90,"old map route selects next")
		app.screen.fight_button.pressed.emit()
		await frames()
	if not await actual_win(app,90):app.queue_free();return
	ck(app.player.state.claimed==90 and not app.player.state.seen.has(M90_STORY),"actual final story pending on receipt")
	var final:Button=app.screen.primary_button
	var final_text:="Về bản đồ" if lang=="vi" else "Back to map"
	ck(final.text==final_text and final.accessibility_name==final_text,"honest localized actual final map CTA")
	var before:Dictionary=app.player.state.duplicate(true)
	final.pressed.emit()
	await frames()
	ck(app.screen_name=="map" and app.screen.selected==90 and app.battle==null,"actual button returns selected final map, never auto-fights")
	before.seen.append(M90_STORY)
	ck(app.player.state==before,"only canonical seen flag changes on final CTA")
	ck(SaveStore.new(path).load_state().player==app.player.state,"ack saved before opening final map")
	app.screen.fight_button.pressed.emit()
	await frames()
	var was_rice:int=app.player.state.rice
	var was_stone:int=app.player.state.stone
	if not await actual_win(app,90):app.queue_free();return
	ck(app.player.state.claimed==90 and app.player.state.rice==was_rice+570 and app.player.state.stone==was_stone+3,"ordinary final replay economics unchanged")
	var replay:Button=app.screen.primary_button
	ck(replay.text==OdLocale.text("Bản đồ"),"replay-only CTA unchanged")
	replay.pressed.emit()
	await frames()
	ck(app.screen_name=="map" and app.screen.selected==90,"actual replay leaves map selected")
	app.go("home")
	await frames()
	ck(app.screen.primary_button.text==OdLocale.text("Chơi lại màn %d",90),"yard original final replay unchanged")
	for a:Node in app.find_children("*","AudioStreamPlayer",true,false):a.stop();a.stream=null
	app.queue_free()
	await frames()

func run()->void:
	for cfg in [["vi",Vector2i(320,568)],["en",Vector2i(412,915)]]:
		await route(cfg[0],cfg[1])
	print("%s patch023 native UI clarity %d/%d"%["PASS" if fails==0 else "FAIL",checks-fails,checks])
	quit(1 if fails else 0)
