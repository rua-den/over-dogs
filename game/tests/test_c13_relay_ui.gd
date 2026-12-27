extends SceneTree
## Real campaign Map -> formation -> native GUI input -> actual simulation -> result.
## Late-game player fixture, not a claim of completing the first 79 missions in this test.
const Main := preload("res://ui/main.tscn")
const Relay := preload("res://ui/relay_display.gd")
const DogView := preload("res://ui/screens/dog_view.gd")
var checks := 0
var failed := 0
var frames := 0
var app: Control
var screen_id := ""
var out := OS.get_environment("OVERDOGS_C13_EVIDENCE")

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL C13 UI ", screen_id, ": ",detail)

func settle(count := 4) -> void:
	for i: int in count: await process_frame

func shot(label: String) -> void:
	if out.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	ck(img != null and img.get_size() == root.size, "exact physical framebuffer size")
	if img != null:
		ck(img.save_png(out.path_join(screen_id+"-"+label+".png"))==OK, "PNG saved")
		frames += 1

func tap_at(v: Vector2) -> void:
	ck(root.get_visible_rect().has_point(v),"pointer within viewport at "+str(v))
	for down: bool in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = v
		e.pressed = down
		root.push_input(e,true)
	await settle(5)

func click(b: Button) -> void:
	var rect := b.get_global_rect()
	ck(b.is_visible_in_tree() and root.get_visible_rect().grow(1).encloses(rect),"full CTA "+b.name+" "+str(rect))
	var sx := root.get_final_transform().get_scale().abs()
	ck(rect.size.x*sx.x >= 43.99 and rect.size.y*sx.y >= 43.99,"44 physical pixels "+b.name+" "+str(rect.size*sx))
	await tap_at(rect.get_center())

func cell(n: int) -> void:
	var board: Control = app.battle.board
	ck(board.cell_px*root.get_final_transform().get_scale().x>=43.99,"board cell at 44 physical pixels, size="+str(board.cell_px))
	await tap_at(board.get_global_transform()*board.centre(n))

func case(lang: String, dims: Vector2i) -> void:
	root.size=dims
	screen_id="%s-%d" % [lang,dims.x]
	var scratch := "user://c13-ui-%s-%d-%d" % [screen_id, OS.get_process_id(),int(Time.get_unix_time_from_system()*1000000)]
	OdLocale.preference_path=scratch+".cfg"
	OdLocale.change(lang)
	app=Main.instantiate()
	app.save_directory=scratch
	app.playtest_enabled=false
	app.bench_enabled=false
	app.today=func() -> String: return "2026-12-27"
	root.add_child(app)
	await settle()
	app.player.set_dog_name("Vàng")
	for i: int in range(1,79):
		for ep: Dictionary in app.player.unseen_epilogues(): app.player.see("epilogue:"+str(ep.id))
		ck(app.player.claim_stage(i).ok,"progression fixture earned stage "+str(i))
	app.player.set_team(["milo","vang","bap","muc","lap"])
	for dog: String in app.player.state.team:
		app.player.state.dogs[dog].level=50
		app.player.state.dogs[dog].star=2
	app.player.see("epilogue:trai-dat-an-toan")
	for id:String in app.player.unseen_stories(): app.player.see("story:"+id)
	var formation79: Array[int]=[22,15,19,20,24]
	var played:=DogBattle.create(Progression.stage_for_battle(79),formation79,app.player.squad_for_stage(79),Progression.foe_pm(79))
	ck(played.run().outcome=="won" and app.player.claim_stage(79,played).ok,"genuine M79 proof opens first delivery")
	app.state.formation=[20,16,18,25,29]
	var saved: Dictionary=app.player.state.duplicate(true)
	app.go("map", {"stage":80})
	await settle(12)
	ck(app.screen.selected==80,"available M80 on map")
	await shot("map")
	await click(app.screen.fight_button)
	var b: Control=app.battle
	ck(b!=null,"actual campaign Map touch opened battle")
	if b==null: app.queue_free(); await settle(); return
	b.finish_loading()
	await settle(10)
	ck(b.squad.size()==5 and b.sim.outcome=="preview","native inert setup, five pups")
	ck(b.start_button.disabled and b.sim.relay_carrier==-1 and b.formation[0]==20,"no carrier: preserved authored lineup, cannot start")
	await shot("empty-satchel")
	await click(b.start_button)
	ck(b.mode==b.Mode.SETUP and b.sim.tick==0,"disabled button cannot begin or accrue credit")
	await cell(20)
	await cell(22)
	ck(not b.start_button.disabled and b.sim.relay_carrier==0 and b.board.tokens[0].relay_carrier,"owner placement enables actual Start")
	await shot("carrier")
	if not b.relay_roster_builder.is_valid():
		ck(false,"missing production Main restoration_squad hook")
		app.queue_free(); await settle(); return
	for target: int in [16,18,25,29]:
		await cell(target)
		ck(b._bench_action.visible,"bench action selected")
		await click(b._bench_action)
	ck(b.squad.size()==1 and b.formation==[22] and b._reserve.size()==4,"one owner + four local reserve")
	await shot("one-dog")
	await click(b._reserve_bar.get_child(1))
	await cell(18)
	ck(b.squad.size()==2 and b.squad[1].id=="bap" and b.formation==[22,18],"real reserve portrait restore selected dog at chosen cell")
	await click(b._reserve_bar.get_child(0))
	await cell(16)
	ck(b.squad.size()==3 and b.squad[1].id=="vang" and b.formation==[22,16,18],"restore respects canonical ordering + cell ownership")
	ck(app.player.state.team==saved.team and app.state.formation==[20,16,18,25,29],"canonical squad and formation unaffected")
	await click(b.reset_button)
	ck(b.squad.size()==5 and b._reserve.is_empty(),"reset returns five; local only")
	await click(b.start_button)
	ck(b.mode==b.Mode.FIGHT and b.sim.outcome.is_empty(),"real legal Start")
	await shot("started")
	b.skip_intro()
	# Step the production sim/renderer in lockstep without real-time waiting for effects.
	while b.sim.outcome.is_empty() and b.sim.tick < 301:
		b.step_sim()
		b.flush()
		b._update_status()
		if b.sim.relay_next==1:
			await shot_once("one-stamp")
	ck(b.sim.outcome=="won" and b.sim.relay_next==2,"actual final delivery, not enemy-wipe shortcut")
	if b.mode==b.Mode.FIGHT: b._end_fight()
	if b.mode==b.Mode.ENDING: b.skip_intro()
	await settle(8)
	ck(b.result_panel!=null,"result mounted")
	if b.result_panel!=null:
		ck(b.result_panel.reason_label.text==Relay.result(b.sim.result()),"delivery result directly from sim n/total")
		await shot("receipt")
		await click(b.result_panel.stats_button)
		ck(b.result_panel.stats_scroll.visible,"actual statistics button")
		await click(b.result_panel.home_button)
	ck(app.player.state.claimed==80,"campaign awarded M80 exactly once")
	var form81:Array[int]=[22,15,19,20,24]
	var m81:=DogBattle.create(Progression.stage_for_battle(81),form81,app.player.squad_for_stage(81),Progression.foe_pm(81))
	ck(m81.run().outcome=="won" and app.player.claim_stage(81,m81).ok,"canonical M81 unlocks M82 for scrolling proof")
	await chapter_headings(lang)
	app.go("map",{"stage":80})
	await settle(12)
	var m:Control=app.screen
	await scroll_to_stage(m,82)
	var preview: String = m._reward_text(82)
	ck((("một bạn mới" if lang=="vi" else "a new friend") in preview) and "Đốm" not in preview,"unearned M82 reward preview keeps the rescue anonymous")
	await shot("map-M82")
	await scroll_to_stage(m,80)
	await shot("map-M80-return")
	await scroll_to_stage(m,79)
	await scroll_to_stage(m,82)
	await late_arrival()
	await retry_after_two_losses()
	await failure_scene(false)
	await failure_scene(true)
	app.queue_free()
	await settle()

var _captured := {}
func shot_once(id: String) -> void:
	var key:=screen_id+id
	if _captured.has(key): return
	_captured[key]=true
	await shot(id)

func run() -> void:
	# Use the shipped content scale. Screenshots are measured in physical pixels.
	
	await bench_route()
	await case("vi",Vector2i(320,568))
	await case("en",Vector2i(412,915))
	for why: String in ["relay_carrier_ko","timeout"]:
		var result:=Relay.result({"reason":why,"relay":{"visited":1,"total":3}})
		ck("1/3" in result and ("fell" in result if why=="relay_carrier_ko" else "timed out" in result), "truthful failure reason "+why)
	var dog:=DogView.new()
	var clip:={"ms":[1180,150],"facing_ms":{"up":[640,420]}}
	dog.art="dalmatian"; dog._ms=650.; dog.facing="up"
	ck(dog._frame_at(clip)==1,"Đốm back advances to frame 1 at 650ms")
	dog.facing="down"
	ck(dog._frame_at(clip)==0,"Đốm front remains frame 0")
	dog.art="milo"; dog.facing="up"
	ck(dog._frame_at(clip)==0,"legacy clock unchanged")
	dog.free()
	await create_timer(.65).timeout # Let the shared battle-music fade/stop before process exit.
	print("C13_RELAY_UI checks=%d failures=%d captures=%d renderer=%s" % [checks,failed,frames,DisplayServer.get_name()])
	if failed==0: print("PASS test_c13_relay_ui: %d checks" % checks)
	quit(1 if failed else 0)

func scroll_to_stage(map: Control, n: int) -> void:
	var hit: Button = map.stage_buttons[n]
	var clip: Rect2 = map.trail_scroll.get_global_rect()
	for i: int in 18:
		var bounds := hit.get_global_rect()
		if clip.grow(1).encloses(bounds): break
		var where := clip.get_center()
		var button := MOUSE_BUTTON_WHEEL_UP if bounds.get_center().y < where.y else MOUSE_BUTTON_WHEEL_DOWN
		for down: bool in [true,false]:
			var event:=InputEventMouseButton.new()
			event.button_index=button; event.position=where; event.pressed=down
			root.push_input(event,true)
		await settle(3)
	ck(clip.grow(1).encloses(hit.get_global_rect()),"actual pointer scroll exposes full stage "+str(n))
	await click(hit)
	await settle(24)
	ck(map.selected==n, "actual route marker selects M"+str(n))


func failure_scene(limited: bool) -> void:
	# QA-only exhibition, deliberately no reward signals connected. KO uses true
	# authored M82; the timeout exercise caps the same stage at 1 tick explicitly.
	var st:=Progression.stage_for_battle(82)
	if limited: st.max_ticks=1
	var offered:=Player.new(app.player.state.duplicate(true))
	offered.state.dogs.milo.level=1; offered.state.dogs.milo.star=1
	var party:=offered.restoration_squad(82,["milo"])
	var previous:int=app.player.state.claimed
	app._show_battle(st,party,Progression.foe_pm(82))
	var b:Control=app.battle
	b.formation.assign([22])
	b.enter_setup()
	await settle()
	await click(b.start_button)
	b.set_process(false)
	b.skip_intro()
	while b.sim.outcome.is_empty():
		b.step_sim()
		b.flush()
	ck(b.sim.reason==("timeout" if limited else "relay_carrier_ko"),"actual sim receipt: "+b.sim.reason)
	b._end_fight()
	b.skip_intro()
	await settle(5)
	ck(b.result_panel.reason_label.text==Relay.result(b.sim.result()),"render actual KO/timeout result")
	ck(not b.result_panel.reason_label.text.contains("quái") and not b.result_panel.reason_label.text.contains("enemies"),"no false wipe text")
	await shot("timeout-qa-one-tick" if limited else "carrier-ko-M82")
	ck(app.player.state.claimed==previous,"no progression from QA exhibition")

func finish_real(b: Control) -> void:
	b.set_process(false)
	b.skip_intro()
	while b.sim.outcome.is_empty():
		b.step_sim()
		b.flush()
	if b.mode==b.Mode.FIGHT: b._end_fight()
	if b.mode==b.Mode.ENDING: b.skip_intro()
	await settle(6)


func expose(btn: Button) -> void:
	var ancestor: Node=btn.get_parent()
	while ancestor!=null:
		if ancestor is ScrollContainer:
			var scroll:=ancestor as ScrollContainer
			for i in 25:
				var r:=scroll.get_global_rect()
				var br:=btn.get_global_rect()
				if r.grow(1).encloses(br): break
				var wheel:=MOUSE_BUTTON_WHEEL_DOWN
				if br.position.y<r.position.y-1: wheel=MOUSE_BUTTON_WHEEL_UP
				elif br.end.x>r.end.x+1: wheel=MOUSE_BUTTON_WHEEL_RIGHT
				elif br.position.x<r.position.x-1: wheel=MOUSE_BUTTON_WHEEL_LEFT
				for down:bool in [true,false]:
					var event:=InputEventMouseButton.new()
					event.button_index=wheel; event.position=r.get_center(); event.pressed=down
					root.push_input(event,true)
				await settle(2)
		ancestor=ancestor.get_parent()


func late_arrival() -> void:
	var before:Array=app.player.state.team.duplicate()
	var saved_cells:Array=app.state.formation.duplicate()
	ck(not app.player.owns_dom(),"M82 first real player does not own Đốm")
	await click(app.screen.fight_button)
	var b:Control=app.battle
	b.finish_loading()
	await settle()
	await cell(20); await cell(22)
	await click(b.start_button)
	await finish_real(b)
	ck(b.sim.outcome=="won" and app.player.state.claimed==82,"M82 first actual campaign settlement")
	if not app.player.owns_dom(): return
	ck(app.player.state.dogs.dom.star==1 and app.player.state.dogs.dom.gear.is_empty() and app.player.state.team==before,"free, bare, one-star Đốm; full squad intact")
	await shot("earned-M82")
	await click(b.result_panel.stats_button)
	ck(b.result_panel.stats_scroll.visible,"M82 actual Stats")
	await shot("earned-stats")
	await click(b.result_panel.list_button)
	ck(app.screen_name=="reward" and "dom" in app.screen.arrivals,"M82 opens actual recruit story")
	if app.screen_name!="reward": return
	await create_timer(1.0).timeout
	var recruit: Control = app.screen.find_child("ArrivalDog",true,false)
	ck(recruit != null and recruit.art=="dalmatian" and recruit.size==Vector2(190,190) and recruit.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR,"Đốm story uses scoped 190px linear native animation")
	await shot("earned-story")
	await click(app.screen.primary_button)
	ck("story:dom" in app.player.state.seen,"story acknowledged")
	app.screen.finish_reveal()
	await shot("earned-reward")
	await click(app.screen.home_button)
	ck(app.screen_name=="home","receipt to yard")
	await click(app.screen.dogs_button)
	var tile:Button=app.screen.dog_buttons.dom
	await expose(tile); await click(tile)
	ck(app.screen_name=="dog" and app.screen.dog_id=="dom" and app.screen.view is TextureRect and app.screen.view.texture.resource_path=="res://assets/portraits/dalmatian.webp","owned profile uses genuine sprite")
	await shot("earned-profile")
	await click(app.screen.back_button); await click(app.screen.back_button)
	ck(app.screen_name=="home","back to yard from owned profile")
	await click(app.screen.bag_button)
	var bag_tile: Button=app.screen.dog_buttons.dom
	await expose(bag_tile); await click(bag_tile)
	ck(app.screen_name=="bag" and app.screen.dog_id=="dom","real bag selects owned Đốm")
	await shot("earned-bag")
	ck(app.player.state.dogs.dom.gear.is_empty(),"inventory visit never equips")
	app.go("map",{"stage":82})
	await settle(8); await click(app.screen.fight_button)
	b=app.battle
	b.finish_loading(); await settle()
	await cell(20); await cell(22)
	await click(b.start_button); await finish_real(b)
	ck(b.sim.outcome=="won" and app.player.state.claimed==82 and app.player.owns_dom(),"actual stage replay")
	ck(not app._pending.is_empty() and not app._pending[-1].first and app._pending[-1].reward.get("dog","")=="","replay receipt cannot grant duplicate")
	ck(app.state.formation==saved_cells and app.player.state.team==before,"all visits and replay preserve team and saved formation")
	await shot("replay-M82")

func retry_after_two_losses() -> void:
	var saved:Array=app.state.formation.duplicate()
	var party:Array=app.player.state.team.duplicate()
	var before_level:int=app.player.state.dogs.milo.level
	app.player.state.dogs.milo.level=1
	app.player.state.rice=999999
	app.open_stage(80)
	var b:Control=app.battle
	b.finish_loading(); await settle()
	await cell(20); await cell(22)
	for n:int in [16,18,25,29]:
		await cell(n); await click(b._bench_action)
	await click(b.start_button)
	await finish_real(b)
	ck(b.sim.reason=="relay_carrier_ko","canonical partial-party loss one")
	# Player returns to original setup from stats/replay controls, not a synthetic hint.
	await click(b.result_panel.stats_button)
	await click(b.result_panel.formation_button)
	await click(b.start_button); await finish_real(b)
	ck(b.sim.reason=="relay_carrier_ko" and app._losses>=2,"canonical partial-party loss two")
	for i in 200:
		if app._hint_shown: break
		app._run_hint()
		await settle(1)
	ck(app.hint!=null and app.hint.result.get("dog","")=="milo","actual solver selected level-up for solo carrier")
	if not is_instance_valid(b.result_panel.hint_button) or not b.result_panel.hint_button.visible: return
	await expose(b.result_panel.hint_button); await click(b.result_panel.hint_button)
	ck(app.screen_name=="dog" and is_instance_valid(app.screen.hint_retry_button),"level hint shows original formation retry")
	if app.screen_name!="dog" or not is_instance_valid(app.screen.hint_retry_button): return
	var retry:Button=app.screen.hint_retry_button
	await expose(retry); await click(retry)
	b=app.battle
	ck(b!=null and b.mode==b.Mode.SETUP and b.formation==[22] and b.squad.size()==1 and b.squad[0].id=="milo" and b._reserve.size()==4 and not b.start_button.disabled,"exact sole courier + legal start + original 4 reserves, no auto-start")
	ck(app.state.formation==saved and app.player.state.team==party,"hint did not change save")
	app.player.state.dogs.milo.level=before_level

func bench_route() -> void:
	var bench=preload("res://ui/bench_screen.gd").new()
	root.add_child(bench)
	bench.start(90)
	for n in [79,80,81,82]:
		bench._stage_index=n-1
		bench._next_fight()
		ck(bench.battle.stage.id==n and bench.battle.mode==bench.battle.Mode.FIGHT,"isolated native benchmark actually starts stage "+str(n))
		if n>=80: ck(bench.battle.sim.relay_carrier>=0,"benchmark owned satchel carrier")
	bench.finish()
	bench.queue_free()
	await settle()

func chapter_headings(lang: String) -> void:
	var wanted: Array = ["Village Post","First Delivery","Bamboo Bridge","Last Lamp"] if lang == "en" else ["Bưu trạm đầu làng","Chuyến đưa đầu","Qua cầu tre","Đèn cuối đường"]
	for n: int in range(79,83):
		app.open_stage(n)
		var b: Control = app.battle
		b.finish_loading()
		await settle(8)
		var label: Label = b.find_child("RestorationStageHeading",true,false)
		ck(label != null and b.stage_name==wanted[n-79] and label.text==wanted[n-79],"canonical localized C13 battle and result title M"+str(n))
		if label == null: continue
		ck(label.get_line_count() <= 2 and label.get_visible_line_count()==label.get_line_count() and not label.clip_text,"every localized title line visible M"+str(n))
		ck(label.text_overrun_behavior==TextServer.OVERRUN_NO_TRIMMING and label.size.y+1 >= label.get_line_height()*label.get_line_count(),"unabridged actual header fits M"+str(n))
		var box: Rect2 = label.get_global_rect()
		ck(root.get_visible_rect().encloses(box) and box.end.x <= b._count_label.get_global_rect().position.x+1,"header and counts remain separated M"+str(n))
		await shot("heading-M%d"%n)
