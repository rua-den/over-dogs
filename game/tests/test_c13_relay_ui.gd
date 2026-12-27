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
	var scratch := "user://c13-ui-%s-%d" % [screen_id, OS.get_process_id()]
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
	app.queue_free()
	await settle()

var _captured := {}
func shot_once(id: String) -> void:
	var key:=screen_id+id
	if _captured.has(key): return
	_captured[key]=true
	await shot(id)

func run() -> void:
	# Explicit physical pixels, not a 360px relayout captured at a fictitious width.
	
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
	print("C13_RELAY_UI checks=%d failures=%d captures=%d renderer=%s" % [checks,failed,frames,DisplayServer.get_name()])
	quit(1 if failed else 0)
