extends "../../post60/zs/ui-audit/probe76.gd"
## Actual main scene controls; the fixture is stage-76 canonical-budget, not an earned campaign.
## Set OD_UI_CAPTURE_DIR only with a graphical display; images stay outside the repository.
const WIN_LAYOUTS := [[16,18,15,25,29],[22,16,18,25,29],[20,16,18,26,28],[17,16,18,22,27],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,26,28],[15,17,19,20,24],[19,17,15,29,25]]
const FINISH_BODY_EN := "The entrance to Mother Nest has closed. Earth is safe. The dogs return home, where their rice bowls wait on the porch."
var folder := ""
var prefix := ""
var shots := 0

func snap(suffix: String) -> void:
	if folder == "" or DisplayServer.get_name() == "headless": return
	await frames(3)
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	ck(pic != null and not pic.is_empty() and pic.get_size() == root.size, "real viewport pixels match requested window")
	if pic != null and not pic.is_empty():
		ck(pic.save_png(folder.path_join(prefix+"-"+suffix+".png")) == OK, "write private screenshot")
		shots += 1

func localized_ending(lang: String) -> String:
	return FINISH_BODY_EN if lang=="en" else str(GameData.stage(78).first_clear_epilogue.text)

func inspect_ending(lang: String, restored: bool) -> void:
	var reward:Control = app.screen
	var copy := localized_ending(lang)
	var card_text := texts(reward)
	ck(reward._presented_epilogues.size()==1 and reward._presented_epilogues[0].id=="trai-dat-an-toan","finale only (distinct from stage 60)")
	ck(copy in card_text and ("Earth is safe" if lang=="en" else "Trái Đất an toàn") in card_text, "native complete localized closing body")
	ck(("What comes next" if lang=="en" else "Chuyện tiếp theo") not in card_text,"final chapter isn't presented as a teaser")
	ck(reward.primary_button==reward.home_button and reward.primary_button.text==("Back home" if lang=="en" else "Về sân nhà"),"primary returns home, not next map")
	visible_geometry(reward.primary_button,app._host,"closing CTA",true)
	var card:Label
	for c:Node in reward.find_children("*","Label",true,false):
		if c.text==copy: card=c;break
	ck(card!=null,"closing text node")
	if card!=null:
		var clip:Control=reward.body.get_parent()
		visible_geometry(card,clip,"entire closing paragraph inside reward/scroll viewport")
	if restored: ck(reward.title_label.text==("Campaign complete" if lang=="en" else "Kết thúc chiến dịch"), "restored heading")
	note("finale restored=%s CTA=%s text=%s" % [restored,reward.primary_button.get_global_rect(),copy])

## The historical 76 probe expected "Boss 78" exactly, but a cleared boss tile
## displays "Boss ✓ 78". Validate the tick, legal lock, label and actual CTA separately.
func ending_map(n:int,lang:String,replay:bool=false) -> void:
	app.go("map",{"stage":n})
	await frames()
	var s:Control=app.screen
	var chapter:=tab(s,12)
	ck(chapter!=null and not chapter.disabled and s.selected==n,"map: real selected chapter/stage")
	ck(chapter.text==("Deep space" if lang=="en" else "Không gian sâu"),"map: locale")
	ck(s.chapter_scroll.get_global_rect().grow(1.).encloses(chapter.get_global_rect()),"map: selected chapter fully visible")
	ck(s.stage_buttons.has(77) and s.stage_buttons.has(78) and not s.stage_buttons.has(79),"map: no fake 79")
	ck(not s.stage_buttons[77].disabled and s.stage_buttons[77].size.is_equal_approx(Vector2(58,58)),"ordinary 77 reachable/not a boss")
	var expected_boss:=("Boss " if lang=="en" else "Trùm ")+("✓ 78" if replay else "78")
	ck(s.stage_buttons[78].size.is_equal_approx(Vector2(96,96)) and expected_boss in texts(s.stage_buttons[78]),"boss label %s vs %s"%[expected_boss,texts(s.stage_buttons[78])])
	ck(s.stage_buttons[78].disabled==(app.player.state.claimed<77),"boss only opens after 77")
	var cost:=100+20*n if not replay else int((100+20*n)*.3)
	var info:=texts(s._info)
	ck(OdLocale.text(GameData.stage(n).name) in info and Player.group(cost) in info,"actual localized map name + preview")
	visible_geometry(s.fight_button,app._host,"actual map CTA",true)
	note("map %d replay=%s boss=%s info=%s" % [n,replay,texts(s.stage_buttons[78]),info])

func gallery() -> void:
	if folder.is_empty():return
	# Actual home and submenus. A fixture selects locked, non-first-day material;
	# unlike the 77/78 path, these shots do not claim earned progression.
	var dir:=scratch.path_join("gallery")
	deep_fixture(dir,77);await mount(dir)
	app.player.state.played=2
	app.go("home");await snap("gallery-home")
	app.screen.open_chest();await snap("gallery-daily-chest")
	if app.overlay!=null:app.close_popup()
	for route:String in ["dogs","dog","bag","team","tower","weekly","daily","shop","photo","settings"]:
		app.go(route,{"dog":"milo"} if route in ["dog","bag"] else {})
		await frames();ck(app.screen_name==route,"gallery actual route "+route);await snap("gallery-"+route)
		if route=="photo":
			app.screen.pose_button.pressed.emit();await snap("gallery-photo-pose2")

func play(n:int,lang:String,weak:bool=false) -> void:
	await ending_map(n,lang)
	await snap("map"+str(n)+("-weak" if weak else ""))
	var purse:Array=[app.player.state.rice,app.player.state.stone]
	app.screen.fight_button.pressed.emit()
	await frames()
	var b:BattleScreen=app.battle
	ck(b!=null and b.stage.id==n,"actual selected stage")
	if b==null:return
	b.finish_loading(); b.set_process(false); await frames()
	var selected:Array[int]=[]
	if not weak:
		for layout:Array in WIN_LAYOUTS:
			var f:Array[int]=[]; f.assign(layout)
			var predictor:=DogBattle.create(b.stage,f,b.squad,b.foe_pm)
			predictor.record_events=false
			if predictor.run().outcome=="won":
				selected=f;break
		ck(not selected.is_empty(),"at least one declared layout can win; no fabricated result")
		if selected.is_empty(): return
		for i:int in selected.size():
			if b.formation[i]!=selected[i]:
				b.tap_cell(b.formation[i]); b.tap_cell(selected[i])
		ck(b.formation==selected,"formation actually changed using board input")
	visible_geometry(b.start_button,app._host,"setup: start",true)
	await snap("setup"+str(n)+("-weak" if weak else ""))
	b.start_button.pressed.emit();b.speed_buttons[4].pressed.emit();b.skip_intro()
	var armed:=false
	for i:int in 5000:
		if b.mode==BattleScreen.Mode.RESULT:break
		b._process(.125)
		if not armed and not b.board.split_warning_cells().is_empty():
			armed=true
			if not weak:await snap("warn"+str(n))
	ck(b.mode==BattleScreen.Mode.RESULT and b.sim.outcome==("lost" if weak else "won"),"true outcome from actual battle")
	if b.result_panel==null:return
	await frames(4)
	await snap("result"+str(n)+("-weak" if weak else ""))
	if weak:
		ck([app.player.state.rice,app.player.state.stone]==purse and app.player.state.claimed==77 and app.player.unseen_epilogues().is_empty(),"defeat 78 pays nothing, shows no ending")
		b.result_panel.formation_button.pressed.emit()
		ck(b.mode==BattleScreen.Mode.SETUP,"defeat returns to formation")
		return
	ck(app.player.state.claimed==n and [app.player.state.rice-purse[0],app.player.state.stone-purse[1]]==[100+20*n,10],"exact first clear reward")
	note("stage %d native win formation=%s tick=%d warning_seen=%s" % [n,selected,b.sim.tick,armed])
	b.result_panel.list_button.pressed.emit();await frames()
	ck(app.screen_name=="reward","real result reached reward")
	if app.screen_name!="reward":return
	app.screen.finish_reveal()
	if n==77:
		ck(app.screen._presented_epilogues.is_empty(),"no ending one stage early")
		app.screen.primary_button.pressed.emit();await frames()
		ck(app.screen_name=="map" and app.screen.selected==78,"stage 77 continue goes to 78")
	else:
		inspect_ending(lang,false)
		await snap("ending-first")

func _run() -> void:
	if GameData.stage_count()!=78:printerr("Expected the 78-stage candidate");quit(2);return
	DirAccess.make_dir_recursive_absolute(scratch)
	OdLocale.preference_path = scratch.path_join("locale.cfg")
	folder=OS.get_environment("OD_UI_CAPTURE_DIR")
	if folder!="":
		if DisplayServer.get_name()=="headless":printerr("Refusing blank headless images");quit(2);return
		DirAccess.make_dir_recursive_absolute(folder)
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang:String in ["vi","en"]:
			current="%dx%d-%s" % [dims.x,dims.y,lang];prefix=current;root.size=dims
			ck(OdLocale.change(lang)==OK,"language")
			if dims==Vector2i(320,568) and lang=="vi":await gallery()
			var dir:=scratch.path_join(current+"-first")
			deep_fixture(dir,77);await mount(dir)
			await play(77,lang)
			if app.player.state.claimed!=77:continue
			await play(78,lang)
			if app.player.state.claimed!=78:continue
			var before:Dictionary=app.player.state.duplicate(true)
			ck(LAST_EPILOGUE not in before.seen and EPILOGUE in before.seen,"unread finite ending; old gate retained")
			await mount(dir)
			ck(app.screen_name=="reward" and app.player.state==before, "cold UI reopen before acknowledgement pays nothing")
			if app.screen_name!="reward":continue
			inspect_ending(lang,true);await snap("ending-reopen")
			app.screen.primary_button.pressed.emit();await frames()
			var after:Dictionary=before.duplicate(true);after.seen.append(LAST_EPILOGUE)
			ck(app.screen_name=="home" and app.player.state==after,"ack changes only distinct final flag and returns to yard")
			await mount(dir)
			ck(app.screen_name=="home" and app.player.state==after and app.player.unseen_epilogues().is_empty(),"reopen acknowledged ending: no repeat")
			await ending_map(78,lang,true)
			var lose:=scratch.path_join(current+"-weak");deep_fixture(lose,78,true);await mount(lose);await play(78,lang,true)
	if is_instance_valid(app):app.free()
	await frames(5)
	print("%s 77/78 native finale route: %d/%d checks; viewport PNG=%d (%s)"%["PASS" if fail_n==0 else "FAIL",ck_n-fail_n,ck_n,shots,DisplayServer.get_name()])
	quit(int(fail_n!=0))
