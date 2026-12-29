extends SceneTree
## Native layout+pointer regression. Isolated named save, no fixture art or simulation edits.
const MAIN := preload("res://ui/main.tscn")
const EPILOGUE := "epilogue:vet-sang-sau-gieng-co"
var checks := 0
var failures := 0
var app: Control
var prefix := ""
var evidence := ""
var scratch := ""

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", prefix, " ", what)

func wait_frames(n: int = 8) -> void:
	for i: int in n:
		await process_frame

func screenshot(label: String) -> void:
	if evidence.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	if shot != null:
		shot.save_png(evidence.path_join(prefix + "-" + label + ".png"))

func click(b: Button) -> void:
	var pos := b.get_global_rect().get_center()
	ck(root.get_visible_rect().has_point(pos), "actual pointer inside viewport: " + b.text)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = pos
	press.pressed = true
	root.push_input(press, true)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)
	await wait_frames(12)

func claim_through(n: int) -> void:
	for v: int in range(app.player.state.claimed + 1, n + 1):
		if v == 61:
			app.player.see(EPILOGUE)
		ck(app.player.claim_stage(v).ok, "isolated stage receipt " + str(v))
	for id: String in app.player.unseen_stories():
		app.player.see("story:" + id)

func fit_stage(n: int, context: String) -> void:
	var m: Control = app.screen
	var target: Button = m.stage_buttons[n]
	var window: Rect2 = m.trail_scroll.get_global_rect().grow(1)
	var marker: Rect2 = target.get_global_rect()
	# Same as actual selected halo (radius node/2+10 px). Ignore tween's short overshoot:
	# after user press we wait its real elapsed 0.25 seconds before comparing.
	var halo := marker.grow(10.0)
	var viewport: Rect2 = app._host.get_global_rect().grow(1)
	ck(m.selected == n and not target.disabled, context + " correct selected stage")
	ck(window.encloses(halo), context + " selected halo fully visible, marker=%s scroll=%s" % [marker,window])
	ck(viewport.encloses(m.fight_button.get_global_rect()) and m.fight_button.size.y >= 56.0, context + " full fixed fight CTA")
	ck(target.size.is_equal_approx(Vector2(96,96) if m._boss(n) else Vector2(58,58)), context + " node hit area intact")
	if m.head_marker != null and n == app.player.state.claimed + 1:
		ck(window.encloses(m.head_marker.get_global_rect().grow(1)), context + " next dog marker fully inside map window")
	if m.chapter_scroll != null and m.chapter_scroll.is_visible_in_tree():
		for tab: Button in m.chapter_buttons:
			if int(tab.get_meta("chapter_id")) == m.chapter:
				ck(m.chapter_scroll.get_global_rect().grow(1).encloses(tab.get_global_rect()), context + " selected chapter tab visible")
	print("GEOM ", prefix, " ",context," selected=",n," marker=",marker," window=",window," CTA=",m.fight_button.get_global_rect())

func profile(id: String) -> void:
	var before: Dictionary = app.player.state.duplicate(true)
	app.go("dog", {"dog":id})
	await wait_frames()
	var d: Control = app.screen
	var scroll: ScrollContainer = d.body.get_parent()
	var viewport: Rect2 = scroll.get_global_rect().grow(1)
	var dog: Dictionary = app.player.state.dogs[id]
	var slots: Dictionary = app.player.state.slots
	var now := Progression.stats(id, dog, slots, app.player.state.team)
	var after := dog.duplicate()
	after.level = mini(int(dog.level) + 1, GameData.economy().growth.max_level)
	var next := Progression.stats(id, after, slots, app.player.state.team)
	var hp_gain: int = next.hp - now.hp
	var power_gain := Fx.points(next.power_m) - Fx.points(now.power_m)
	var expected := {
		"hp": Player.group(now.hp) + (" (+%d)" % hp_gain if hp_gain > 0 else ""),
		"power": Player.group(Fx.points(now.power_m)) + (" (+%d)" % power_gain if power_gain > 0 else ""),
		"speed": str(now.speed)}
	for key: String in ["hp","power","speed"]:
		var icon: TextureRect = d.find_child("Stat_" + key, true, false)
		var value: Label = icon.get_parent().get_parent().get_child(1)
		ck(viewport.encloses(icon.get_global_rect()) and viewport.encloses(value.get_global_rect()), "%s %s icon+value entirely above initial fold" % [id,key])
		ck(value.text == expected[key], id+" exact current stat and next-level gain "+key)
	var stat_tip: Label = d.find_child("ProfileSpeedContext",true,false)
	ck(stat_tip != null and viewport.encloses(stat_tip.get_global_rect()) and stat_tip.text == OdLocale.text("Tốc cao → thanh lượt đầy nhanh hơn."),id+" explicit speed context above fold")
	var preview: Label = d.find_child("SkillPreview",true,false)
	var exact := DogBattle.skill_preview(Progression.build_unit(id,dog,slots,app.player.state.team))
	ck(preview.text == exact, id+" exact skill numbers unchanged")
	if exact.contains("ATB"):
		var context: Label = d.find_child("ProfileAtbContext",true,false)
		ck(context != null and context.text == OdLocale.text("ATB = thanh lượt. Đầy thanh thì hành động."), id+" contextual ATB in normal skill card")
	var entry: Button = d.find_child("SkillDetails",true,false)
	ck(viewport.encloses(entry.get_global_rect()), id+" skill entry initially visible")
	ck(d.find_child("ProfileLoadout",true,false).find_children("Slot_*","VBoxContainer",true,false).size() == 4, id+" four read-only gear slots retained")
	ck(app._host.get_global_rect().grow(1).encloses(d.primary_button.get_global_rect()), id+" fixed level CTA")
	ck(d.view.get_global_rect().end.y <= scroll.global_position.y+1, id+" portrait stays pinned")
	await screenshot("profile-"+id)
	scroll.ensure_control_visible(entry)
	await wait_frames()
	await click(entry)
	ck(app.overlay != null and app.player.state == before, id+" actual skill button opens without mutating player")
	if app.overlay != null:
		var info: Label = app.overlay.find_child("SkillExplanation",true,false)
		ck(info.text == OdLocale.text(d.Texts.SKILLS[GameData.dog(id).skill.kind][1]), id+" full written skill explanation retained")
		if DogBattle.skill_preview(Progression.build_unit(id,app.player.state.dogs[id],app.player.state.slots,app.player.state.team)).contains("ATB"):
			var context: Label = app.overlay.find_child("SkillAtbContext",true,false)
			ck(context != null and not context.text.is_empty(),id+" contextual ATB explanation in skill modal")
		await screenshot("skill-"+id)
		var close: Button = app.overlay.find_children("*","Button", true,false).back()
		await click(close)
		ck(app.overlay == null and app.player.state == before,id+" no skill purchase/level spend")
	print("PROFILE ",prefix," ",id," scroll=",viewport," portrait=",d.view.get_global_rect())

func run_case(lang: String, dims: Vector2i) -> void:
	prefix = lang+"-"+str(dims.x)
	root.size = dims
	scratch = "user://mobile_clarity_%s_%d_%d" % [lang,dims.x,OS.get_process_id()]
	OdLocale.preference_path = scratch+".cfg"
	OdLocale.change(lang)
	app=MAIN.instantiate()
	app.save_directory=scratch
	app.today=func() -> String: return "2026-12-25"
	app.playtest_enabled=false
	app.bench_enabled=false
	root.add_child(app)
	await wait_frames()
	app.player.set_dog_name("Vàng")
	app.go("map", {"stage":1, "lesson":true})
	await wait_frames()
	fit_stage(1,"lesson map")
	await screenshot("map-lesson")
	var first: Control = app.screen
	ck(first.stage_buttons[2].disabled and first.fight_button.disabled,"locked stage and CTA before lesson selection")
	ck(first.stage_buttons[2].accessibility_name.contains(OdLocale.text("Chưa mở khóa")), "localized locked stage accessibility")
	var start_state: Dictionary = app.player.state.duplicate(true)
	await click(first.stage_buttons[2])
	ck(first.selected==1 and first.fight_button.disabled and app.player.state==start_state,"locked tap has no effect")
	await click(first.stage_buttons[1])
	ck(not first.fight_button.disabled and app.player.state==start_state,"real lesson node selection enables CTA only")
	claim_through(10)
	app.player.state.rice=2060
	app.player.state.dogs.vang.level=2
	app.player.state.dogs.muc.level=1
	app.player.state.dogs.vang.gear={"collar":{"item":"tin-collar","tier":1}}
	await profile("vang")
	await profile("muc")
	app.player.set_team(["vang","muc","bao","bap","lap"])
	var route := {"dog":"muc","hint_target_level":10,"hint_stage":11,"hint_formation":[29,28,19,24,25],"hint_team":["vang","muc","bao","bap","lap"]}
	app.go("dog",route)
	await wait_frames()
	var hint: Control = app.screen
	var visible := (hint.body.get_parent() as ScrollContainer).get_global_rect().grow(1)
	ck(hint.hint_button!=null and visible.encloses(hint.hint_button.get_global_rect()),"suggested exact level CTA above fold")
	ck(hint.hint_retry_button!=null and hint.hint_stage==11 and hint.hint_formation==[29,28,19,24,25],"exact retry context preserved")
	ck(hint.hint_button.text.contains(Player.group(1800)) and hint.max_button==null,"1→10 full cost shown, conflicting max suppressed")
	await screenshot("profile-level-hint")
	# Open and select a previously cleared boss, a current chapter boss, and the late end boss.
	app.go("map",{"stage":5})
	await wait_frames()
	fit_stage(5,"initial boss5")
	await screenshot("map-boss5")
	var m: Control=app.screen
	m.trail_scroll.ensure_control_visible(m.stage_buttons[10])
	await wait_frames()
	await click(m.stage_buttons[10])
	await create_timer(0.32,true,false,true).timeout
	await wait_frames()
	fit_stage(10,"actual tap boss10")
	await screenshot("map-boss10")
	# A deliberate manual scroll stays put while scene/particle updates continue.
	m.trail_scroll.scroll_vertical=500
	await wait_frames()
	var manual: int=m.trail_scroll.scroll_vertical
	await wait_frames(15)
	ck(m.trail_scroll.scroll_vertical==manual,"manual map scrolling not snapped back")
	claim_through(77)
	app.go("map",{"stage":78})
	await wait_frames()
	fit_stage(78,"last campaign boss78")
	await screenshot("map-last78")
	m=app.screen
	ck(not m.stage_buttons.has(79),"no phantom next stage")
	ck(m.stage_buttons.keys()==[76,77,78],"real final chapter only")
	# Select stage77 then boss78 through actual touch/click after chapter scroll.
	m.trail_scroll.ensure_control_visible(m.stage_buttons[77])
	await wait_frames()
	await click(m.stage_buttons[77])
	await create_timer(0.32,true,false,true).timeout
	await wait_frames()
	fit_stage(77,"actual tap stage77")
	m.trail_scroll.ensure_control_visible(m.stage_buttons[78])
	await wait_frames()
	await click(m.stage_buttons[78])
	await create_timer(0.32,true,false,true).timeout
	await wait_frames()
	fit_stage(78,"actual reselect final boss78")
	for stream: Node in root.find_children("*","AudioStreamPlayer",true,false):
		stream.stop()
		stream.stream=null
	app.free()
	await wait_frames()
	if DirAccess.dir_exists_absolute(scratch):
		for file: String in DirAccess.get_files_at(scratch):
			DirAccess.remove_absolute(scratch.path_join(file))
		DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(OdLocale.preference_path)

func run() -> void:
	evidence=OS.get_environment("OD_MOBILE_CLARITY_EVIDENCE")
	if not evidence.is_empty():
		DirAccess.make_dir_recursive_absolute(evidence)
	for code: String in ["vi","en"]:
		for dims: Vector2i in [Vector2i(320,568),Vector2i(390,844)]:
			await run_case(code,dims)
	var success := checks > 0 and failures == 0
	print("PASS " if success else "FAIL ", "mobile clarity: ", checks-failures, "/", checks, " checks")
	quit(0 if success else 1)
