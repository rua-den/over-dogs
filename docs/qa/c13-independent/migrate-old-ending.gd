extends SceneTree
const MAIN:=preload("res://ui/main.tscn")
func _initialize()->void:call_deferred("rail")
func pauseframe(n:=4)->void:
	for i in n:await process_frame
func rail()->void:
	var a:=OS.get_cmdline_user_args()
	if a.size()!=2 or not a[0].begins_with("/tmp/overdogs-c13-qa-native-") or not a[1].begins_with("/tmp/overdogs-c13-qa-migrate-"):quit(2);return
	for read:bool in [false,true]:
		var dir:=str(a[1]).path_join("was_read" if read else "unread")
		DirAccess.make_dir_recursive_absolute(dir)
		var file:=dir.path_join("save.json")
		if DirAccess.copy_absolute(str(a[0]).path_join("after-78-ack.json" if read else "after-78.json"),file)!=OK:quit(2);return
		var original:=FileAccess.get_sha256(file)
		var app:=MAIN.instantiate();app.save_directory=dir;app.playtest_enabled=false;app.today=func()->String:return "2026-12-27"
		root.add_child(app);await pauseframe()
		if app.screen_name!=("home" if read else "reward") or app.player.state.claimed!=78 or app.player.owns_dom() or original!=FileAccess.get_sha256(file):quit(1);return
		var expected:=79 if read else 78
		if app.max_open_stage()!=expected or app.player.frontier_story_pending()==read:quit(1);return
		var before:Dictionary=app.player.state.duplicate(true);var orig_count:int=app.state.battles
		if not read:
			if app.screen_name!="reward" or app.screen.home_button==null:quit(1);return
			app.screen.home_button.pressed.emit();await pauseframe()
			if app.screen_name!="home" or original==FileAccess.get_sha256(file):quit(1);return
		if app.max_open_stage()!=79 or not app.player.state.seen.has("epilogue:trai-dat-an-toan"):quit(1);return
		app.screen.primary_button.pressed.emit();await pauseframe()
		if app.screen_name!="battle" or app.battle.stage.id!=79 or app.player.state.claimed!=78 or app.state.battles!=orig_count:quit(1);return
		for k:String in ["rice","shards","bag","dogs","team","stone","meal"]:
			if app.player.state.get(k)!=before.get(k):quit(1);return
		print("EXACT_OLD_V5 was_read=",read," initial_max=",expected," actual_home_CTA_to_M79_setup=true original_sha=",original," no_wallet_or_battle_change=true")
		app._music.stop();app._sound.stop();app.queue_free();await create_timer(.55).timeout;await pauseframe()
	quit(0)
