extends SceneTree
const MAIN=preload("res://ui/main.tscn")
const BS=preload("res://ui/battle_screen.gd")
var args:=OS.get_cmdline_user_args()
var app:Control
func _initialize()->void:call_deferred("rail")
func waitframes(n:=4)->void:
	for i in n:await process_frame
func rail()->void:
	var ok:=await trial()
	if app:
		app._music.stop()
		app._sound.stop()
		app.queue_free()
	await create_timer(0.7).timeout
	await waitframes(15)
	quit(0 if ok else 1)
func trial()->bool:
	if args.size()!=2 or not args[0].begins_with("/tmp/overdogs-c13-qa-loss-") or not args[1].begins_with("/tmp/overdogs-c13-qa-native-"):return false
	DirAccess.make_dir_recursive_absolute(args[0])
	if DirAccess.copy_absolute(args[1],args[0].path_join("save.json"))!=OK:return false
	root.size=Vector2i(320,568);app=MAIN.instantiate();app.save_directory=args[0];app.playtest_enabled=false;app.today=func()->String:return "2026-12-27"
	root.add_child(app);await waitframes()
	var p:Player=app.player;var perm:=["bao","dau","bong","xoay","xu"]
	if not p.set_team(perm).ok or not p.choose_meal("chao").ok:return false
	app.save_now()
	var before=p.state.duplicate(true);var gone:=int(app.state.battles)
	app.screen.map_button.pressed.emit();await waitframes();app.screen.fight_button.pressed.emit();await waitframes()
	var b:BS=app.battle;if b.stage.id !=80:return false
	for i in range(4,0,-1):
		b.board.cell_tapped.emit(b.formation[i]);await waitframes(1)
		if not b._bench_action.visible or b._bench_action.disabled:return false
		b._bench_action.pressed.emit();await waitframes(1)
	if b.squad.size()!=1 or b.squad[0].id!="bao" or b.squad[0].loaned or b.formation!=[22] or b.start_button.disabled or p.state.team!=perm:return false
	b.start_button.pressed.emit();await waitframes(1);b.set_process(false)
	var j:=0
	while b.mode!=BS.Mode.RESULT and j<4000:b._process(.25);j+=1
	if b.sim.outcome!="lost" or b.sim.reason!="relay_carrier_ko":
		print("DIFFERENT NATURAL OUTCOME ",b.sim.outcome," ",b.sim.reason);return false
	for key:String in ["claimed","dogs","shards","rice","stone","bag","team","seen","slots"]:
		if before.get(key)!=p.state.get(key):printerr("UNEXPECTED_CHANGE ",key);return false
	if int(app.state.battles)!=gone+1 or p.state.meal.left!=before.meal.left-1 or p.state.meal.id!="chao" or not app._pending.is_empty() or p.owns_dom():return false
	var saved:=FileAccess.get_sha256(args[0].path_join("save.json"))
	app._on_fight_finished(b.sim.result(),80)
	if p.state.meal.left!=4 or app.state.battles!=gone+1 or FileAccess.get_sha256(args[0].path_join("save.json"))!=saved:return false
	print("NATIVE_KO M80: genuine legal 1/5 setup via selected dogs' bench button; old roster Bao Lv",p.state.dogs.bao.level,", actual carrier KO tick ",b.sim.tick,". No first-clear, reward, dog, party, gear, inventory, rice/stone/shards, seen or receipt changed. Precisely one normal lost battle and one legitimately consumed meal 5→4, no duplicate callback change, disk SHA ",saved)
	return true
