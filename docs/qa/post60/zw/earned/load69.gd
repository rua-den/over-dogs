extends SceneTree
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const SOURCE := "user://qa_earned69/save.json"
const EXPECTED := "69f1c0d0992abc7f45ab39ca6fb5727517aedb4b5350861154e21a2cdab6f6a7"
var failed := false
func _initialize() -> void:
	call_deferred("_run")
func must(ok: bool, why: String) -> void:
	if not ok:
		printerr("FAIL ",why)
		failed=true
func _run() -> void:
	var old_volume: float=Sfx.volume
	Sfx.volume=0
	# Copy only an isolated fixture. Never write the original.
	var dir := "user://qa_exact69_"+str(Time.get_ticks_usec())
	must(FileAccess.get_sha256(SOURCE)==EXPECTED,"exact earned case checksum")
	must(DirAccess.make_dir_absolute(dir)==OK,"isolated directory")
	must(DirAccess.copy_absolute(SOURCE,dir.path_join(SaveStore.MAIN))==OK,"copy fixture")
	var original := SaveStore.new(dir).load_state()
	var day: String=original.player.day
	var app: Control=preload("res://ui/main.tscn").instantiate()
	app.save_directory=dir
	app.today=func() -> String:return day
	app.playtest_enabled=false
	root.add_child(app)
	for i in 4: await process_frame
	must(app.store.last_load_status in ["ok","recovered"],"native load")
	must(original.version==5 and app.player.state.claimed==69,"v5 earned state loaded")
	must(app.player.state==original.player,"player data unchanged on load")
	must(app.max_open_stage()==69 and GameData.stage_count()==69,"exact final stage 69 not placeholder70")
	must(GameData.stage(70).is_empty(),"no speculative 70")
	app.go("map",{"stage":70})
	for i in 4:await process_frame
	must(app.screen_name=="map" and app.screen.selected==69,"future map selection clamps to69")
	must(FileAccess.get_sha256(SOURCE)==EXPECTED,"source unchanged")
	print("SEAM69 source=",FileAccess.get_sha256(SOURCE)," version=",original.version," claimed=",app.player.state.claimed," focus=",app.player.state.focus," shards=",app.player.state.shards," team=",app.player.state.team," max_open=",app.max_open_stage()," map=",app.screen.selected)
	app.free()
	Sfx.volume=old_volume
	for f in DirAccess.get_files_at(dir):DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	print("SEAM69 ","FAIL" if failed else "PASS")
	for i in 5:await process_frame
	quit(1 if failed else 0)
