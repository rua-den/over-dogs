extends SceneTree
## Fresh private saves only: real native Home buttons, campaign fight and payouts.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
var app: Control
var checks:=0
var failures:=0
var day:="2026-12-25"
var folder:="user://daily_e2e_%d" % Time.get_ticks_usec()

func ck(ok:bool,reason:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL daily host: ",reason)

func _initialize()->void: run.call_deferred()

func frames()->void:
	await process_frame
	await process_frame

func press(button:Button)->void:
	ck(is_instance_valid(button) and not button.disabled and button.is_visible_in_tree(),"native CTA enabled")
	if is_instance_valid(button) and not button.disabled: button.pressed.emit()
	await frames()

func key_hit(code: Key)->void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	root.push_input(key, true)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	root.push_input(release, true)
	await frames()

func mount(path:String)->void:
	if app!=null: app.free()
	app=MAIN.instantiate()
	app.save_directory=path
	app.today=func()->String: return day
	root.add_child(app)
	await frames()

func write_v3(path:String,paid:bool)->String:
	var state:=SaveStore.default_state()
	var p:=Player.new(state.player,func()->String:return day)
	for n:int in [1,2]:
		p.claim_stage(n)
	for mon:Dictionary in p.state.dogs.values():
		mon.level=15
	for story:String in p.unseen_stories(): p.see("story:"+story)
	p.state.imported=true
	p.state.sound=false
	p.state.played=2
	p.state.day=day
	p.state.last_played=day
	p.state.coins=9
	p.state.days=[{"day":day,"daily":paid,"replays":0}]
	state.version=3
	var body:=JSON.stringify(state)
	var raw:=JSON.stringify({"version":3,"revision":4,"body":body,"checksum":("3\n4\n"+body).sha256_text()})
	DirAccess.make_dir_recursive_absolute(path)
	var file:=FileAccess.open(path.path_join(SaveStore.MAIN),FileAccess.WRITE)
	file.store_string(raw);file.close()
	return raw

func fight()->void:
	var battle:Battle=app.battle
	battle.set_process(false)
	await press(battle.start_button)
	battle.skip_intro()
	battle.speed_button.grab_focus()
	var pace: int = battle.speed
	await key_hit(KEY_ENTER)
	ck(battle.speed == Battle.SPEEDS[(Battle.SPEEDS.find(pace) + 1) % 3] and not battle.paused, "focused Enter cycles exactly once")
	pace = battle.speed
	await key_hit(KEY_SPACE)
	ck(battle.speed == Battle.SPEEDS[(Battle.SPEEDS.find(pace) + 1) % 3] and not battle.paused, "focused Space cycles exactly once")
	battle.speed_button.release_focus()
	await key_hit(KEY_SPACE)
	ck(battle.paused,"unfocused Space still pauses")
	await key_hit(KEY_SPACE)
	ck(not battle.paused,"unfocused Space resumes")
	for click_index in 3:
		if battle.speed == 4: break
		battle.speed_button.pressed.emit()
	var loops:=0
	while battle.mode!=Battle.Mode.RESULT and loops<2900:
		battle._process(0.25)
		loops+=1
	ck(battle.mode==Battle.Mode.RESULT and battle.sim.outcome=="won","normal campaign win, no fake settlement")
	await frames()

func run()->void:
	var paid:=folder.path_join("paid")
	var prior:=write_v3(paid,true)
	await mount(paid)
	await press(app.screen.chest_button)
	ck(app.screen_name=="daily" and app.screen.chest_button.disabled and app.screen.quest_button.disabled,"previous v3 combined chest is closed")
	ck(FileAccess.get_file_as_string(paid.path_join(SaveStore.MAIN))==prior,"read-only preview leaves v3 bytes alone")
	var path:=folder.path_join("progress")
	var old:=write_v3(path,false)
	await mount(path)
	ck(app.screen_name=="home" and app.state.version==4 and app.store.last_revision==4, "v3 loaded as v4, same revision")
	var rice0:int=app.player.state.rice
	var stone0:int=app.player.state.stone
	await press(app.screen.chest_button)
	await press(app.screen.chest_button)
	ck(app.screen_name=="daily" and app.screen.chest_button.disabled and app.player.state.rice-rice0==280 and app.player.state.stone-stone0==60,"2 stage shares at cleared 2")
	ck(FileAccess.get_file_as_string(path.path_join(SaveStore.BACKUP))==old,"v3 bytes saved unchanged on first v4 write")
	ck(int(JSON.parse_string(FileAccess.get_file_as_string(path.path_join(SaveStore.MAIN))).version)==4,"v4 file envelope")
	await mount(path)
	await press(app.screen.chest_button)
	ck(app.screen.chest_button.disabled and app.screen.quest_button.text=="Tới bản đồ","half-paid restored; no free win")
	await press(app.screen.quest_button)
	ck(app.screen_name=="map","quest opens normal campaign map")
	await press(app.screen.fight_button)
	await fight()
	ck(app.player.state.claimed==3 and app.player.daily_status().finished,"valid stage 3 settled/quest ready")
	await press(app.battle.result_panel.stats_button)
	await press(app.battle.result_panel.list_button)
	# Complete/leave the native stage-reward page, then return to the same yard chest.
	if app.screen_name=="reward":
		while app.screen_name=="reward":
			await press(app.screen.primary_button)
	app.go("home")
	await frames()
	await press(app.screen.chest_button)
	var p:Player=app.player
	var qrice:int=p.state.rice
	var qstone:int=p.state.stone
	var qcoins:int=p.state.coins
	var qshards:Dictionary=p.state.shards.duplicate()
	ck(app.screen.quest_button.text=="Nhận quà nhiệm vụ","native panel offers quest share")
	# Exercise the save-failed/Retry path; currencies and receipt move atomically.
	app.store.blocked_file=SaveStore.MAIN
	await press(app.screen.quest_button)
	ck(app.unsaved!="" and p.state.rice-qrice==140 and p.state.stone-qstone==10 and p.state.coins-qcoins==1 and p.state.shards==qshards,"remaining share uses stage 2 not newly cleared 3, held once")
	ck(app.screen.chest_button.disabled and app.screen.quest_button.disabled,"both local CTAs closed while retrying save")
	app.store.blocked_file=""
	app.retry_save()
	await frames()
	ck(app.unsaved=="","Retry wrote both ledger and payout")
	await mount(path)
	await press(app.screen.chest_button)
	ck(app.screen.chest_button.disabled and app.screen.quest_button.disabled and app.player.state.coins==qcoins+1,"exactly one quest persisted across retry/reload")
	var before: Dictionary = app.player.state.duplicate(true)
	ck(not app.player.claim_daily("quest",day).ok and not app.player.claim_daily("chest",day).ok and before==app.player.state,"duplicate requests leave save untouched")
	day="2026-12-26"
	app.go("home");await frames()
	await press(app.screen.chest_button)
	ck(not app.screen.chest_button.disabled and app.screen.quest_button.text=="Tới bản đồ","next day resets both, no stale completion")
	app.free()
	print("PASS" if failures==0 else "FAIL"," Daily native v4 route: ",checks," checks, ",failures," failures; v3 -> home -> campaign -> chest+quest -> refused write -> retry -> reload")
	quit(0 if failures==0 else 1)
