extends SceneTree
## Actual pointer route, no resource injection. Native screenshot optional via OD_ENGAGEMENT_OUT.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
const Report := preload("res://ui/battle_fx/report.gd")
var checks := 0
var failures := 0
var screenshot_dir := ""
var scenario_day := "2026-12-01"

func _initialize() -> void:
	run.call_deferred()

func ck(value: bool, why: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL engagement ", why)

func frames(n: int=5) -> void:
	for i: int in n: await process_frame

func click(at: Vector2) -> void:
	ck(root.get_visible_rect().has_point(at), "pointer in viewport")
	var e := InputEventMouseButton.new()
	e.position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	root.push_input(e,true)
	e = e.duplicate()
	e.pressed=false
	root.push_input(e,true)
	await frames()

func press(b: Button) -> void:
	if not is_instance_valid(b):
		ck(false,"missing button")
		return
	ck(b.is_visible_in_tree() and not b.disabled, "actual button enabled "+b.accessibility_name)
	ck(root.get_visible_rect().encloses(b.get_global_rect()), "entire button visible "+b.accessibility_name)
	await click(b.get_global_rect().get_center())

func cell(b: Battle, at: int) -> void:
	await click(b.board.global_position+b.board.centre(at))

func shot(name_: String) -> void:
	if screenshot_dir.is_empty() or DisplayServer.get_name()=="headless":return
	await frames(3)
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	ck(im.save_png(screenshot_dir.path_join(name_+".png"))==OK,"real framebuffer "+name_)



var app:Control
func tap(b:Button)->void:
	var parent=b.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer:
			parent.ensure_control_visible(b)
		parent=parent.get_parent()
	await frames()
	await press(b)
func run()->void:
	root.size=Vector2i(390,844)
	OdLocale.preference_path="user://qa_gameplay_recovery_locale.cfg"
	OdLocale.change("vi")
	app=MAIN.instantiate()
	app.save_directory="user://qa_gameplay_earned_replay"
	app.today=func()->String:return scenario_day
	app.playtest_enabled=false;app.bench_enabled=false
	root.add_child(app);await frames()
	ck(app.screen_name=="home" and app.player.state.claimed==8 and app.player.state.rice==1520,"exact earned save copy")
	var start_rice:int=app.player.state.rice
	for id:String in ["milo","muc","vang","bap","lap"]:
		await tap(app.screen.dogs_button)
		ck(app.screen_name=="dogs","dogs list")
		await tap(app.screen.dog_buttons[id])
		ck(app.screen_name=="dog" and app.screen.dog_id==id,"correct profile")
		for i:int in 3:
			await tap(app.screen.primary_button)
		ck(app.player.state.dogs[id].level==4,"actual three +1 taps")
		await tap(app.screen.back_button)
		await tap(app.screen.back_button)
		ck(app.screen_name=="home","return yard")
	ck(app.player.state.rice==320,"actual legal 1200 rice spent")
	await tap(app.screen.bag_button)
	var sets:Array=[["vang","tin-collar"],["vang","field-vest"],["vang","guard-band"],["vang","leather-paws"],["milo","red-collar"],["milo","cloth-band"],["muc","reed-collar"],["muc","blue-band"]]
	for equip:Array in sets:
		var dog:String=equip[0];var item:String=equip[1]
		var slot:String=GameData.item(item).slot
		if app.screen.dog_id!=dog:await tap(app.screen.dog_buttons[dog])
		if app.screen.slot!=slot:await tap(app.screen.tab_buttons[slot])
		ck(app.screen.item_buttons.has(item+":1"),"item in earned bag "+item)
		if app.screen.item_buttons.has(item+":1"):
			await tap(app.screen.item_buttons[item+":1"])
			await tap(app.screen.selected_action)
		ck(app.player.state.dogs[dog].gear.get(slot,{}).get("item","")==item,"worn exact earned item "+item)
	await tap(app.screen.back_button)
	ck(app.screen_name=="home","return yard from bag")
	await tap(app.screen.bowl_button)
	var chao:Button=root.find_child("Meal_chao",true,false)
	await tap(chao)
	ck(app.player.state.meal.id=="chao","actual free meal")
	await tap(app.screen.map_button)
	ck(app.screen_name=="map" and app.screen.selected==9,"correct frontier")
	await tap(app.screen.fight_button)
	var b:Battle=app.battle
	b.finish_loading();b.set_process(false);await frames()
	ck(b.formation==[17,16,15,25,29],"preserve original formation")
	await tap(b.start_button);b.skip_intro()
	await tap(b.speed_buttons[4])
	for j:int in 8000:
		if b.mode==Battle.Mode.RESULT:break
		b._process(.125)
	await frames()
	ck(b.mode==Battle.Mode.RESULT and b.sim.outcome=="won" and b.sim.tick==142,"actual earned UI recovery wins M9")
	print("RECOVERY claimed=",app.player.state.claimed," ticks=",b.sim.tick," outcome=",b.sim.outcome," pre-fight rice spent=",start_rice-320," current rice=",app.player.state.rice," event trace ",JSON.stringify(b.sim.events).sha256_text()," checks=",checks," failures=",failures)
	for node:Node in root.find_children("*","AudioStreamPlayer",true,false):node.stop();node.stream=null
	app.free();await frames()
	quit(int(failures>0))
