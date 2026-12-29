extends SceneTree
## Replays the reproducible M11 loss from OC's disposable route. No real saves
## or gameplay code modifications: fixture matches its owned roster, build,
## team, formation, 2,060 rice, post-stage10 frontier.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
const TODAY := "2026-12-25"
var checks := 0
var failures := 0
var app: Control
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)
func frames(n: int = 6) -> void:
	for i: int in n: await process_frame
func tap(node: Button) -> void:
	if node == null or not node.is_visible_in_tree() or node.disabled:
		ck(false, "actual pointer target missing/disabled")
		return
	var ancestor := node.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(node)
		ancestor = ancestor.get_parent()
	await frames()
	var at := node.get_global_rect().get_center()
	ck(root.get_visible_rect().has_point(at), "visible actual pointer target " + node.text)
	var press := InputEventMouseButton.new()
	press.position = at
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	root.push_input(press,true)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release,true)
	await frames()
func fixture() -> void:
	app.player.set_dog_name("Vàng")
	for n: int in range(1,11):
		ck(app.player.claim_stage(n).ok,"fixture claim " + str(n))
	for id: String in app.player.unseen_stories():
		app.player.see("story:" + id)
	ck(app.player.set_team(["vang","muc","bao","bap","lap"]).ok, "exact owned OC team")
	app.state.formation = [29,28,19,24,25]
	app.player.state.rice = 2060
	app.player.state.meal = {"id":"","left":0}
	# Exact observed QA equip/level state, before the misleading 1→2 hint click.
	for id: String in app.player.state.dogs:
		app.player.state.dogs[id].level = 1
		app.player.state.dogs[id].star = 1
		app.player.state.dogs[id].gear = {}
	app.player.state.dogs.vang.level = 2
	app.player.state.dogs.vang.gear = {"collar":{"item":"tin-collar","tier":1},"vest":{"item":"field-vest","tier":1}}
	app.player.state.dogs.muc.gear = {"band":{"item":"guard-band","tier":1},"paws":{"item":"leather-paws","tier":1}}
	app.player.state.dogs.bao.gear = {"collar":{"item":"red-collar","tier":1}}
	app.player.state.dogs.lap.gear = {"band":{"item":"blue-band","tier":1},"collar":{"item":"reed-collar","tier":1},"paws":{"item":"soft-paws","tier":1},"vest":{"item":"leather-vest","tier":1}}
	app.player.state.dogs.milo.gear = {"band":{"item":"cloth-band","tier":1},"collar":{"item":"red-collar","tier":1}}
func play(b: Battle) -> void:
	b.finish_loading()
	b.set_process(false)
	if b.mode == Battle.Mode.SETUP:
		await tap(b.start_button)
	b.skip_intro()
	for click_index in 3:
		if b.speed == 4: break
		await tap(b.speed_button)
	for i: int in 2800:
		if b.mode == Battle.Mode.RESULT: break
		b._process(0.25)
		if i % 160 == 0: await frames(1)
	await frames()
	ck(b.mode == Battle.Mode.RESULT, "actual battle reaches result")

func test_case(lang: String, dims: Vector2i) -> void:
	root.size = dims
	OdLocale.preference_path = "user://level_hint_%s_%d.cfg" % [lang,OS.get_process_id()]
	OdLocale.change(lang)
	app=MAIN.instantiate()
	app.today=func() -> String: return TODAY
	app.save_directory="user://level_hint_%s_%d" % [lang,OS.get_process_id()]
	app.playtest_enabled=false
	app.bench_enabled=false
	root.add_child(app)
	await frames()
	fixture()
	app.open_stage(11)
	await frames()
	var b: Battle = app.battle
	await play(b)
	ck(b.sim.outcome=="lost",lang+" first real M11 loss")
	if b.sim.outcome!="lost":
		app.free()
		return
	if not b.result_panel.replay_button.is_visible_in_tree():
		await tap(b.result_panel.stats_button)
	await tap(b.result_panel.replay_button)
	await play(b)
	ck(b.sim.outcome=="lost",lang+" second real M11 loss")
	# Main's real LossHint solver (not a fabricated result/button).
	for i: int in 500:
		if b.result_panel.hint_button != null: break
		app._run_hint()
		await frames(1)
	ck(b.result_panel.hint_button!=null and app.hint!=null and app.hint.done, lang+" verified hint visible")
	if b.result_panel.hint_button==null or app.hint==null:
		app.free()
		return
	var found: Dictionary=app.hint.result.duplicate(true)
	ck(found.get("dog","")=="muc" and found.get("display",{}).get("level",0)==10, lang+" exact verified M11 level target")
	print("M11 ",lang," ",dims," hint=",found," loss_ticks=",b.sim.tick)
	if found.get("dog","")!="muc" or found.get("display",{}).get("level",0)!=10:
		app.free()
		return
	var before: Dictionary=app.player.state.duplicate(true)
	await tap(b.result_panel.hint_button)
	ck(app.screen_name=="dog" and app.screen.dog_id=="muc" and app.screen.hint_target_level==10,"real hint CTA targets Mực→10")
	ck(app.player.state==before,"opening suggested target makes no edits/spend")
	var h: Control=app.screen
	ck(h.hint_title.text.ends_with(OdLocale.text("%s cấp %d → %d",[app.player.dog_name("muc"),1,10])) and h.hint_title.text.contains("Mức đề xuất" if lang=="vi" else "Suggested target"),"localized explicit suggested current→target")
	ck(h.hint_stage==11 and h.hint_formation==[29,28,19,24,25] and h.hint_team==["vang","muc","bao","bap","lap"],"exact stage, team and formation snapshot")
	ck(h.hint_button.text.contains(Player.group(1800)) and h.hint_button.accessibility_name==h.hint_button.text,"quoted 1→10 cost 1800 accessible")
	ck(h.max_button==null and not h.primary_button.disabled,"ambiguous max suppressed; +1 stays")
	var viewport: Rect2=h.body.get_parent().get_global_rect()
	ck(viewport.encloses(h.hint_button.get_global_rect()),"exact target CTA visible without scroll at initial profile")
	await tap(h.primary_button)
	h=app.screen
	ck(app.player.state.dogs.muc.level==2 and app.player.state.rice==2020 and h.hint_target_level==10,"voluntary +1 costs 40 and retains target")
	ck(h.hint_title.text.ends_with(OdLocale.text("%s cấp %d → %d",[app.player.dog_name("muc"),2,10])) and h.hint_button.text.contains(Player.group(1760)),"remaining quote 2→10 recomputed 1760")
	ck(h.hint_stage==11 and h.hint_formation==[29,28,19,24,25],"origin survives one-level rebuild")
	await tap(h.hint_button)
	h=app.screen
	ck(app.player.state.dogs.muc.level==10 and app.player.state.rice==260,"exact target voluntary upgrade costs 1760; no overlevel")
	ck(h.hint_button==null and h.hint_title.text.contains(OdLocale.text("Đã đạt")),"reached summary, no duplicate target CTA")
	for id: String in before.dogs:
		if id!="muc": ck(app.player.state.dogs[id]==before.dogs[id],"other dog unchanged "+id)
	# Explicit Retry button returns to the same setup, even if disposable
	# fixture changes the stored formation after receiving the hint.
	ck(h.hint_retry_button!=null and h.hint_stage==11 and h.hint_retry_button.text.contains("Đội hình cũ" if lang=="vi" else "Original formation") and h.hint_retry_button.accessibility_name==h.hint_retry_button.text,"reached suggestion explicitly offers original formation retry")
	app.state.formation=[25,28,19,24,29]
	await tap(h.hint_retry_button)
	ck(app.screen_name=="battle" and app.battle.mode==Battle.Mode.SETUP and app.battle.formation==[29,28,19,24,25],"explicit retry restores exact tested layout, never auto-starts")
	await play(app.battle)
	ck(app.battle.sim.outcome=="won" and app.player.state.claimed==11,"actual M11 same formation wins after suggested target")
	print("M11 ",lang," ",dims," target=10 victory_ticks=",app.battle.sim.tick)
	app.go("home")
	await frames()
	# Back from a valid hint clears the context; ordinary same dog has no card.
	app._apply_hint({"dog":"muc","display":{"kind":"level","level":10}})
	await frames()
	await tap(app.screen.back_button)
	ck(app.screen_name=="dogs","normal Back from hint dog")
	await tap(app.screen.dog_buttons.muc)
	ck(app.screen.hint_target_level==0 and app.screen.hint_title==null,"ordinary dog navigation clears contextual hint")
	app.go("home")
	await frames()
	# A stale hint to an unowned/borrowed dog never navigates to or levels a fallback.
	var old: Dictionary=app.player.state.duplicate(true)
	app._apply_hint({"dog":"tuyet","display":{"kind":"level","level":10}})
	ck(app.screen_name=="home" and app.player.state==old,"unowned hint returns safely")
	app._apply_hint({"dog":"muc","display":{"kind":"level","level":"12"}})
	ck(app.screen_name=="dog" and app.screen.dog_id=="muc" and app.screen.hint_target_level==0,"invalid typed target gives ordinary same dog")
	app.player.state.rice=1000 # isolated quote-staleness fixture, not campaign claim
	app._apply_hint({"dog":"muc","display":{"kind":"level","level":12}})
	await frames()
	h=app.screen
	ck(h.hint_button!=null and not h.hint_button.disabled,"initial affordable quote")
	app.player.state.rice=500 # quote is now stale
	await tap(h.hint_button)
	h=app.screen
	ck(app.player.state.dogs.muc.level==10 and app.player.state.rice==500 and h.hint_button.disabled and h.hint_shortage!=null,"stale quote cannot spend or level, updates visible shortage")
	ck(h.hint_shortage.text==OdLocale.text("Thiếu %s cơm",Player.group(340)),"explain remaining shortage 340")
	app.player.state.dogs.muc.level=int(GameData.economy().growth.max_level)
	app._apply_hint({"dog":"muc","display":{"kind":"level","level":int(GameData.economy().growth.max_level)}})
	await frames()
	ck(app.screen.hint_button==null and app.screen.hint_title.text.contains(OdLocale.text("Đã đạt")),"already maxed suggestion reached, no upgrade action")
	app.free()
	await frames()

func run() -> void:
	await test_case("vi",Vector2i(320,568))
	await test_case("en",Vector2i(390,844))
	print("%s level hint target: %d/%d" % ["PASS" if failures==0 else "FAIL",checks-failures,checks])
	quit(int(failures!=0))
