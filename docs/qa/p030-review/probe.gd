extends SceneTree
## Independent design probe. Isolated mature fixture, no changes to shipped game.
## Usage: xvfb-run ... godot --path game --audio-driver Dummy --script ABS/probe_ui.gd -- ABS/out vi 320 568
## To make review reproducible, record candidate commit/tree and pinned engine outside this script.
const MAIN := preload("res://ui/main.tscn")
const BS := preload("res://ui/battle_screen.gd")
const BoardScript := preload("res://ui/board.gd")
const FIXTURE := "res://tests/fixtures/c16-pilot/0/save.json"
const FIXTURE_SHA := "75f16bd9b440c438e7f563f1d9e48542b3198615552620512e4e78df0868b3d4"
var main: Control
var out: String
var checks := 0
var failures: Array[String] = []
var measures := {}
var captures := []
func _initialize() -> void:
	run.call_deferred()
func frames(n: int = 5) -> void:
	for i in n:
		await process_frame
func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures.append(label)
		printerr("DESIGN FAIL ", label)
	return ok
func rect(c: Control) -> Rect2:
	return root.get_final_transform() * c.get_global_rect()
func measure(c: Control, key: String) -> bool:
	if not check(is_instance_valid(c) and c.is_visible_in_tree(), "visible " + key):
		return false
	var r := rect(c)
	measures[key] = {"rect": [r.position.x,r.position.y,r.size.x,r.size.y], "accessible":c.accessibility_name}
	return check(Rect2(Vector2.ZERO, Vector2(root.size)).grow(1).encloses(r), "unclipped "+key)
func tap_at(pt: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.position=pt
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	root.push_input(e,true)
	var release := e.duplicate() as InputEventMouseButton
	release.pressed=false
	root.push_input(release,true)
	await frames()
func click(b: Button, key: String) -> bool:
	if not measure(b,key):
		return false
	if not check(not b.disabled,"enabled "+key):
		return false
	await tap_at(b.get_global_rect().get_center())
	return true
func press_key(keycode: Key) -> void:
	var key:=InputEventKey.new()
	key.keycode=keycode
	key.pressed=true
	root.push_input(key,true)
	var up:=key.duplicate() as InputEventKey
	up.pressed=false
	root.push_input(up,true)
	await frames()
func shot(key: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not check(image != null and not image.is_empty() and image.get_size()==root.size, "real framebuffer "+key):
		return
	var dst := out.path_join(key+".png")
	check(image.save_png(dst)==OK, "write "+key)
	captures.append({"file":dst.get_file(),"sha256":FileAccess.get_sha256(dst),"width":image.get_width(),"height":image.get_height()})
func capture_yard() -> bool:
	var h = main.screen
	check(h._bottom.size.y <= 112, "two row logical dock budget")
	check(h.primary_button.global_position.y < h.map_button.global_position.y, "primary above dock")
	for b in [h.dogs_button,h.bag_button,h.team_button,h.map_button,h.primary_button,h.modes_button,h.lesson_button,h.settings_button]:
		if not measure(b,"yard/"+str(b.accessibility_name)): return false
		check(minf(rect(b).size.x,rect(b).size.y)>=44, "physical 44px "+str(b.accessibility_name))
	var bottom: Rect2 = h._bottom.get_global_rect()
	measures["yard/dock-logical-height"]=bottom.size.y
	measures["yard/dock-physical-height"]=rect(h._bottom).size.y
	for node in [h.bowl_button,h.chest_button,h.photo_button]:
		if node!=null and node.is_visible_in_tree():
			check(not node.get_global_rect().intersects(bottom), "yard prop clear bottom")
			if h._tasks!=null: check(not node.get_global_rect().intersects(h._tasks.get_global_rect()),"yard prop clear tasks")
	for dog: Control in h.dogs:
		check(not dog.get_global_rect().intersects(bottom),"yard dog clear dock "+str(dog.get("dog_id")) )
	await shot("yard")
	if not await click(h.modes_button,"yard/modes"): return false
	if not check(main.overlay!=null,"mode popup"): return false
	var candidates: Array[Node] = main.overlay.find_children("*","Button",true,false)
	for b: Button in candidates:
		measure(b,"mode/"+str(b.name))
		check(minf(rect(b).size.x,rect(b).size.y)>=44,"mode button touch safe")
	check(main.overlay.find_child("Mode_tower",true,false)!=null,"tower offered")
	check(main.overlay.find_child("Mode_weekly",true,false)!=null,"weekly offered")
	check(main.overlay.find_child("Mode_expedition",true,false)!=null,"expedition offered")
	await shot("modes")
	# Modal center blocks background; actual shade tap should close only this chooser.
	await tap_at(Vector2(5,5))
	check(main.overlay==null,"outside shade closes Modes")
	if main.overlay!=null:
		if not await click(main.overlay.find_child("CloseModes",true,false),"close-fallback"): return false
	check(root.gui_get_focus_owner()==h.modes_button,"close returns focus")
	if not await click(h.modes_button,"yard/modes-reopen"): return false
	if not check(main.overlay!=null,"reopen modes"): return false
	await click(main.overlay.find_child("Mode_expedition",true,false),"mode/expedition-enter")
	return check(main.screen_name=="expedition","real mode route")
func choose_winning(b: BS) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed=28724
	var cells: Array[int] = []
	cells.assign(b.formation)
	for attempt: int in 300:
		var trial:=DogBattle.create(b.stage,cells,b.squad,b.foe_pm)
		if trial!=null:
			trial.record_events=false
			if trial.run().outcome=="won":
				return cells
		var free := range(15,30)
		cells.clear()
		for i: int in b.squad.size():
			cells.append(free.pop_at(rng.randi_range(0,free.size()-1)))
	return []
func position_team(b: BS, cells: Array[int]) -> bool:
	for i: int in cells.size():
		if b.formation[i]==cells[i]: continue
		if not await click(b.board.cell_buttons[b.formation[i]],"arrange-%d-from-%d"%[b.stage.wave,i]):return false
		if not await click(b.board.cell_buttons[cells[i]],"arrange-%d-to-%d"%[b.stage.wave,i]):return false
	return check(b.formation==cells,"actual position change")
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=4:
		printerr("usage: -- output-directory locale width height")
		quit(2);return
	out=args[0]
	root.size=Vector2i(int(args[2]),int(args[3]))
	var fresh_root: String = "user://od-design-fresh-%s"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(fresh_root)
	OdLocale.preference_path=fresh_root.path_join("locale.cfg")
	check(OdLocale.change(args[1])==OK,"fresh locale")
	main=MAIN.instantiate()
	main.save_directory=fresh_root
	main.today=func()->String:return "2026-12-27"
	main.playtest_enabled=false
	main.bench_enabled=false
	root.add_child(main)
	await frames(10)
	main.player.set_dog_name("Milo")
	main.go("home")
	await frames(10)
	check(main.screen.modes_button==null,"fresh modes hidden")
	check(main.screen.primary_button.text==OdLocale.text("Học chơi · Màn 1"),"fresh primary lesson")
	await shot("fresh-yard")
	if await click(main.screen.primary_button,"fresh/lesson"):
		check(main.screen_name=="map" and main.screen.lesson,"fresh genuine CTA route")
	main.free()
	await frames(8)
	var isolated: String = "user://od-design-%s"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(isolated)
	OdLocale.preference_path=isolated.path_join("locale.cfg")
	check(OdLocale.change(args[1])==OK,"locale")
	check(FileAccess.get_sha256(FIXTURE)==FIXTURE_SHA,"genuinely earned M90 fixture unchanged")
	check(DirAccess.copy_absolute(ProjectSettings.globalize_path(FIXTURE),isolated.path_join(SaveStore.MAIN))==OK,"fixture local copy")
	main=MAIN.instantiate()
	main.save_directory=isolated
	main.today=func()->String:return "2026-12-27"
	main.playtest_enabled=false
	main.bench_enabled=false
	root.add_child(main)
	await frames(12)
	if not check(main.screen_name=="home","true mature yard"):
		finish();return
	if not await capture_yard():
		finish();return
	if not await click(main.screen.primary_button,"expedition/start"):
		finish();return
	for n: int in range(1,6):
		var b: BS=main.battle
		if not check(b!=null and b.mode==BS.Mode.SETUP and b.stage.wave==n,"actual W%d setup"%n):
			break
		if b.is_loading(): b.finish_loading()
		await frames()
		var bosses:Array=[]
		var comparators:Array=[]
		for token in b.board.tokens:
			if token.unit.is_foe:
				if token.is_boss(): bosses.append(token)
				if token.unit.roster_id=="bo":comparators.append(token)
		if n==1:
			check(bosses.is_empty(),"W1 zero boss")
			await shot("w1-setup")
		elif n==5:
			check(bosses.size()==1,"W5 exactly one boss")
			if not bosses.is_empty():
				var boss=bosses[0]
				check(boss.unit.roster_id=="oc-me" and boss.shown_cell==11,"W5 authored boss cell11")
				check(comparators.size()==1 and comparators[0].shown_cell==13 and comparators[0].unit.art==boss.unit.art and not comparators[0].is_boss(),"W5 same-art ordinary unit distinguished")
				var boss_cell:int=boss.shown_cell
				var boss_title:String=OdLocale.text("Trùm · %s",OdLocale.text(boss.unit.name))
				var normal_cell:int=comparators[0].shown_cell if not comparators.is_empty() else -1
				var normal_title:String=OdLocale.text("Trùm · %s",OdLocale.text(comparators[0].unit.name)) if normal_cell>=0 else ""
				await shot("w5-setup")
				if await click(b.board.cell_buttons[boss_cell],"w5-boss"):
					check(b.board.card.visible and b.board._card_title.text.begins_with(boss_title),"localized boss inspector")
					await shot("w5-boss-inspector")
				if normal_cell>=0 and await click(b.board.cell_buttons[normal_cell],"w5-normal"):
					check(b.board.card.visible and not b.board._card_title.text.begins_with(normal_title),"normal inspector not falsely boss")
					await shot("w5-normal-inspector")
				await click(b.board.cell_buttons[0],"w5-clear-inspector")
		var cells:=choose_winning(b)
		if not check(not cells.is_empty(),"valid deterministic formation W%d"%n):
			break
		if not await position_team(b,cells) or not await click(b.start_button,"w%d-start"%n):
			break
		if not check(b.mode==BS.Mode.FIGHT,"actual Start"):
			break
		b.set_process(false)
		b.skip_intro()
		if n==5:
			for step: int in 2:
				b._process(.25)
			await frames()
			await shot("w5-live-initial")
			if await click(b.pause_button,"pause"):
				check(b.paused,"press Pause")
				var current:int=b.speed
				for i:int in 3:
					var expected:int=[2,4,1][[1,2,4].find(current)]
					if not await click(b.speed_button,"speed-%d"%expected): break
					check(b.speed==expected and b.paused and b.speed_button.text.contains(str(expected)),"cycle while paused")
					await shot("w5-paused-speed-%d"%expected)
					current=expected
				# Last click focused the cycle. Keyboard accept should cycle it, not resume.
				check(root.gui_get_focus_owner()==b.speed_button, "speed focused")
				var previous:int=b.speed
				await press_key(KEY_ENTER)
				var after:int=[2,4,1][[1,2,4].find(previous)]
				check(b.speed==after and b.paused, "focused Enter cycles without pause change")
				await shot("w5-keyboard-cycle")
				await click(b.pause_button,"resume")
				check(not b.paused,"resume independent")
				await shot("w5-live-resumed")
		if b.speed!=4:
			for step: int in 3:
				if b.speed==4: break
				await click(b.speed_button,"w%d-accelerate-%d"%[n,step])
		for i:int in 8000:
			if b.mode==BS.Mode.RESULT:break
			b._process(.25)
		if not check(b.mode==BS.Mode.RESULT and b.sim.outcome=="won","actual earned W%d"%n):break
		await frames(8)
		if n==5: await shot("w5-result")
		if n<5 and not await click(b.result_panel.list_button,"w%d-next"%n):break
	finish()
func finish() -> void:
	var f:=FileAccess.open(out.path_join("design-receipt.json"),FileAccess.WRITE)
	if f!=null:
		f.store_string(JSON.stringify({"checks":checks,"failures":failures,"render":DisplayServer.get_name(),"dimensions":[root.size.x,root.size.y],"language":OdLocale.language,"captures":captures,"metrics":measures},"\t")+"\n");f.close()
	print("DESIGN checks=",checks," failures=",failures.size()," captures=",captures.size())
	quit(0 if failures.is_empty() else 1)

