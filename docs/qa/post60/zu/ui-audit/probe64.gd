extends SceneTree
## Actual native scenes, UI signals, and deterministic battle progression;
## synthetic fixture only to reach layout states, not player balance/retention proof.
const MainScene := preload("res://ui/main.tscn")
const BattleScreen := preload("res://ui/battle_screen.gd")
const TODAY := "2026-12-24"
const YESTERDAY := "2026-12-23"
const EPILOGUE := "epilogue:vet-sang-sau-gieng-co"
const FORM: Array[int] = [17, 16, 27, 19, 18]
var app: Control
var ck_n := 0
var fail_n := 0
var notes := 0
var current := ""
var scratch := "user://zu_ux_" + str(OS.get_process_id())

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	ck_n += 1
	if not ok:
		fail_n += 1
		printerr("FAIL ", current, " ", label)

func note(label: String) -> void:
	notes += 1
	print("OBS ", current, " ", label)

func frames(count: int = 12) -> void:
	for i: int in count:
		await process_frame

func texts(node: Node) -> String:
	var lines: PackedStringArray = []
	for ch: Node in node.find_children("*", "Label", true, false):
		if (ch as Label).is_visible_in_tree():
			lines.append((ch as Label).text)
	return " | ".join(lines)

func visible_geometry(control: Control, parent: Control, label: String, touch: bool = false) -> void:
	var a := control.get_global_rect()
	var b := parent.get_global_rect().grow(1.0)
	ck(control.is_visible_in_tree() and b.encloses(a) and a.size.x > 0 and a.size.y > 0, "%s rect=%s host=%s" % [label,a,b])
	if touch:
		ck(a.size.y >= 44.0, "%s touch h=%f" % [label, a.size.y])
	if control is Label:
		var l: Label = control
		ck(l.get_visible_line_count() >= l.get_line_count(), "%s text lines %d/%d '%s'" % [label,l.get_visible_line_count(),l.get_line_count(),l.text])

func write_fixture(dir: String, cleared: int, strong: bool) -> void:
	var st := SaveStore.default_state()
	var p := Player.new(st.player,func() -> String: return YESTERDAY)
	for n: int in range(1,cleared+1):
		if n == 61:
			p.see(EPILOGUE)
		assert(p.claim_stage(n).ok)
	for id: String in p.unseen_stories():
		p.see("story:" + id)
	p.state.imported = true
	p.state.sound = false
	p.refresh_day()
	p = Player.new(st.player,func() -> String: return TODAY)
	p.refresh_day()
	for dog: Dictionary in p.state.dogs.values():
		dog.level = 60 if strong else 1
		dog.star = 5 if strong else 1
		dog.gear = {"collar":{"item":"tin-collar","tier":3},"vest":{"item":"field-vest","tier":3},"band":{"item":"guard-band","tier":3},"paws":{"item":"runner-paws","tier":3}} if strong else {}
	for key: String in GameData.SLOTS:
		p.state.slots[key] = 20 if strong else 0
	st.formation = FORM.duplicate()
	st.speed = 4
	assert(SaveStore.new(dir).save_state(st) == OK)

func mount(dir: String) -> void:
	if is_instance_valid(app):
		app.free()
	app = MainScene.instantiate()
	app.save_directory = dir
	app.today = func() -> String: return TODAY
	app.playtest_enabled = false
	app.bench_enabled = false
	root.add_child(app)
	await frames()

func tab(screen: Control, id: int) -> Button:
	for button: Button in screen.chapter_buttons:
		if int(button.get_meta("chapter_id")) == id:
			return button
	return null

func inspect_map(lang: String, first: bool) -> void:
	app.go("map", {"stage":64})
	await frames()
	var screen: Control = app.screen
	var urban := tab(screen,8)
	ck(urban != null and not urban.disabled and screen.selected == 64,"C1 chapter unlocked, stage64 selected")
	ck(urban.text == ("Urban" if lang == "en" else "Đô thị"),"C1 localized chapter")
	ck(screen.stage_buttons.has(64) and not screen.stage_buttons[64].disabled,"C1 native stage64 open")
	ck(not screen.stage_buttons.has(GameData.stage_count()+1), "C1 no fabricated route")
	ck(not screen.stage_buttons.has(65) or screen.stage_buttons[65].disabled,"C1 future stage65 locked")
	visible_geometry(screen.fight_button,app._host,"C1 fight CTA",true)
	ck(urban.size.y >= 44 and screen.stage_buttons[64].size.y >= 44,"C1 map node+tab hitbox")
	var map_text := texts(screen._info)
	ck(("Early market" if lang == "en" else "Chợ sớm") in map_text,"C1 localized stage title")
	ck(("1,380" if lang == "en" else Player.group(1380)) in map_text or Player.group(1380) in map_text,"C1 1380 reward preview")
	ck(("10 stones" if lang == "en" else "10 đá") in map_text,"C1 10 stones first-clear preview")
	note("C1 host=%s route='%s' info='%s'" % [app._host.size,screen.route_status.text,map_text])

func inspect_daily(lang: String) -> void:
	app.go("daily")
	await frames()
	var s: Control = app.screen
	var t := texts(s)
	note("daily first-open claimed=%d ledger=%s labels='%s'" % [app.player.state.claimed,app.player.daily_status(),t])
	ck(Player.group(2600) in t and Player.group(1300) in t, "daily cap: 2600 chest + 1300 quest prior to first claim; text="+t)
	for pair: Array in [["Quà hôm nay","Today's rewards"],["Rương vắng nhà","Away chest"],["Dẫn đàn ra trận","Take the pack to battle"]]:
		var expected: String = pair[1] if lang == "en" else pair[0]
		var found: Label
		for l: Node in s.find_children("*","Label",true,false):
			if l.text == pair[0] or l.text == pair[1]:
				found = l as Label
				break
		ck(found != null and String(found.tr(found.text)) == expected and found.get_total_character_count() == expected.length(),"daily heading actual shaping: "+expected)
		if found != null:
			note("daily heading raw='%s' translated='%s' shaped=%d expected=%d" % [found.text,found.tr(found.text),found.get_total_character_count(),expected.length()])
	visible_geometry(s.chest_button,app._host,"daily chest CTA",true)
	visible_geometry(s.quest_button,app._host,"daily quest CTA",true)

func battle_route(lang: String, expected: String) -> void:
	var start_rice: int = app.player.state.rice
	var start_stone: int = app.player.state.stone
	await inspect_map(lang,true)
	var screen: Control = app.screen
	screen.fight_button.pressed.emit()
	await frames()
	var b: BattleScreen = app.battle
	ck(b != null and b.stage.id == 64,"C3 real Map→Stage64 setup")
	if b == null: return
	b.finish_loading()
	b.set_process(false)
	await frames()
	ck(b.mode == BattleScreen.Mode.SETUP,"C3 real setup")
	visible_geometry(b.start_button, app._host,"C3 start",true)
	visible_geometry(b._text_label, app._host,"C3 rule text")
	ck(("Lamps" if lang == "en" else "Đèn:") in b._text_label.text,"C3 lightning hint localized: "+b._text_label.text)
	var board := b.board
	ck(board.sim.stage.get("light_cells",[]) == GameData.stage(64).light_cells,"C3 native board has exact authored lamp cell list")
	var s: float = board.cell_px
	var lamp_cells: Array = board.sim.stage.light_cells
	var r := clampf(s*.067,3.0,6.0)
	var top := .18*s - 1.6*r
	var bottom := .18*s + 1.6*r
	ck(top>=0.0 and bottom<=s-15.0,"C3/4 lamp bounding geometry clear of bottom bars, top/bottom=%f/%f bar_top=%f"%[top,bottom,s-15])
	ck(board._terrain_marks.get_index() > board._units_layer.get_index() and board._terrain_marks.get_index()<board._fx_layer.get_index(),"C3/4 real marker draw layer above units below FX")
	note("lamp geometry: radius=%f badge y=%f..%f hp-strip starts=%f layer index %d/%d/%d" % [r,top,bottom,s-15,board._units_layer.get_index(),board._terrain_marks.get_index(),board._fx_layer.get_index()])
	note("C3 board rect=%s cell=%f origin=%s lamps=%s setup='%s'" % [board.get_global_rect(),s,board.origin,lamp_cells,b._text_label.text])
	for cell: int in lamp_cells:
		var c: Button = board.cell_buttons[cell]
		visible_geometry(c, board, "C3 lit cell %d"%cell)
	for u: DogUnit in board.sim.units:
		if u.roster_id != "buom-den": continue
		board.cell_buttons[u.cell].pressed.emit()
		await frames()
		ck(board.card.visible,"C3 lamp moth card")
		visible_geometry(board.card,board,"C3 moth card")
		ck(("Lamp moth" if lang == "en" else "Bướm Đèn") in texts(board.card) and ("shortest" if lang == "en" else "đường ngắn") in texts(board.card),"C3 moth card actual label "+texts(board.card))
		note("C3 moth card='"+texts(board.card)+"'")
		break
	b.start_button.pressed.emit()
	b.speed_buttons[4].pressed.emit()
	b.skip_intro()
	await frames()
	ck(b.mode == BattleScreen.Mode.FIGHT,"C4 native battle started")
	visible_geometry(b.pause_button, app._host,"C4 pause",true)
	ck(board.sim.stage.light_cells == lamp_cells,"C4 native lamps persist")
	for i: int in 8000:
		if b.mode == BattleScreen.Mode.RESULT: break
		b._process(.125)
		if i == 30:
			await frames(2)
			note("C4 tick=%d native tokens=%d/%d bars=%s" % [b.sim.tick,board.tokens.size(),b.sim.units.size(),board.tokens[0].show_bars])
			ck(board.tokens.size()==b.sim.units.size() and board.tokens[0].show_bars,"C4 actual fight tokens have bars")
	await frames()
	ck(b.mode == BattleScreen.Mode.RESULT and b.sim.outcome == expected,"native result expected %s got %s tick %d" % [expected,b.sim.outcome,b.sim.tick])
	if b.result_panel == null: return
	var p := b.result_panel
	var result_text := texts(p)
	note("C5/C6 outcome=%s tick=%d panel='%s'" % [b.sim.outcome,b.sim.tick,result_text])
	visible_geometry(p.replay_button,app._host,"C5/C6 replay",true)
	visible_geometry(p.formation_button,app._host,"C5/C6 formation",true)
	visible_geometry(p.list_button,app._host,"C5/C6 return",true)
	visible_geometry(p.title_label,app._host,"C5/C6 title")
	visible_geometry(p.seconds_label,app._host,"C5/C6 seconds")
	if p.reason_label.visible:
		visible_geometry(p.reason_label,app._host,"C5/C6 reason")
	for line: Label in p.rows:
		visible_geometry(line,app._host,"C5/C6 contribution")
	var expected_title := ("VICTORY" if lang=="en" else "THẮNG") if expected=="won" else ("DEFEAT" if lang=="en" else "THUA")
	var actual_title := String(p.title_label.tr(p.title_label.text))
	ck(actual_title == expected_title and p.title_label.get_total_character_count() == expected_title.length(),"C5/C6 actual localized title shaping")
	note("C5/C6 title raw='%s' translated='%s' shaped=%d expected=%d" % [p.title_label.text,actual_title,p.title_label.get_total_character_count(),expected_title.length()])
	if expected == "won":
		ck(app.player.state.rice == start_rice+1380 and app.player.state.stone == start_stone+10,"C5 actual reward matches preview")
		p.list_button.pressed.emit()
		await frames()
		ck(app.screen_name=="reward","C5 actual result→reward")
		if app.screen_name != "reward":return
		app.screen.finish_reveal()
		await frames()
		var reward_text := texts(app.screen)
		note("C5 actual reward='"+reward_text+"'")
		ck(Player.group(1380) in reward_text and ("10 forge stones" if lang=="en" else "10 đá rèn") in reward_text,"C5 actual shown 1380+10")
		visible_geometry(app.screen.home_button,app._host,"C5 home CTA",true)
	else:
		ck(app.player.state.claimed == 63 and app.player.state.rice == start_rice and app.player.state.stone == start_stone,"C6 defeat no grant")
		p.formation_button.pressed.emit()
		await frames()
		ck(b.mode==BattleScreen.Mode.SETUP,"C6 actual return formation")
		visible_geometry(b.start_button,app._host,"C6 retry start",true)

func _run() -> void:
	ck(GameData.stage_count() >= 64,"candidate contains actual Stage64")
	if GameData.stage_count() < 64: quit(2); return
	for dims: Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		for lang: String in ["vi","en"]:
			current="%s %s" % [dims,lang]
			root.size=dims
			ck(OdLocale.change(lang)==OK,"locale set")
			var locked_dir := scratch.path_join(current.replace(" ","")+"-locked")
			write_fixture(locked_dir,62,true)
			await mount(locked_dir)
			app.go("map",{"stage":64})
			await frames()
			var locked := tab(app.screen,8)
			ck(locked != null and locked.disabled and app.screen.selected == 63,"C1 urban locked before clear63")
			var win_dir := scratch.path_join(current.replace(" ","")+"-win")
			write_fixture(win_dir,63,true)
			await mount(win_dir)
			note("requested viewport=%s logical app=%s root=%s" % [dims,app.size,root.size])
			await inspect_daily(lang)
			await battle_route(lang,"won")
			var lose_dir := scratch.path_join(current.replace(" ","")+"-lose")
			write_fixture(lose_dir,63,false)
			await mount(lose_dir)
			await battle_route(lang,"lost")
	if is_instance_valid(app):
		app.free()
	await frames(24)
	print("ZU64 UI %d/%d checks, failures=%d observations=%d HEADLESS ONLY" % [ck_n-fail_n,ck_n,fail_n,notes])
	quit(0 if fail_n==0 else 1)
