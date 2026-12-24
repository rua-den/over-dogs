extends SceneTree
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const SOURCE := "user://qa_earned75/save.json"
const EXPECTED := "8461fcea56471bc5281a2cc1cd583c045d5b85d25de874efa6c7c48918125b88"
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
	var dir := "user://qa_exact75_"+str(Time.get_ticks_usec())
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
	must(original.version==5 and app.player.state.claimed==75,"v5 earned state loaded")
	must(app.player.state==original.player,"player data unchanged on load")
	must(app.max_open_stage()==75 and GameData.stage_count()==75,"exact final stage 75 not placeholder76")
	must(GameData.stage(76).is_empty(),"no speculative 76")
	app.go("map",{"stage":76})
	for i in 4:await process_frame
	must(app.screen_name=="map" and app.screen.selected==75,"future map selection clamps to75")
	must(FileAccess.get_sha256(SOURCE)==EXPECTED,"source unchanged")
	print("SEAM75 source=",FileAccess.get_sha256(SOURCE)," version=",original.version," claimed=",app.player.state.claimed," focus=",app.player.state.focus," shards=",app.player.state.shards," team=",app.player.state.team," max_open=",app.max_open_stage()," map=",app.screen.selected)
	for node: Node in root.find_children("*","AudioStreamPlayer",true,false):
		(node as AudioStreamPlayer).stop()
		(node as AudioStreamPlayer).stream=null
	app.free()
	Sfx.volume=old_volume
	for f in DirAccess.get_files_at(dir):DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	print("SEAM75 ","FAIL" if failed else "PASS")
	for i in 30:await process_frame
	quit(1 if failed else 0)
