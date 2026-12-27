extends SceneTree
const MAIN:=preload("res://ui/main.tscn")
const BS:=preload("res://ui/battle_screen.gd")
var app:Control
func _initialize()->void:call_deferred("rail")
func frames(n:=5)->void:
	for i in n:await process_frame
func ck(cond:bool, reason:String)->bool:
	if not cond:printerr("ROUNDTRIP_FAIL ",reason)
	return cond
func tap(b:Button)->bool:
	if not ck(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled,"action missing"):return false
	b.pressed.emit();await frames();return true
func rail()->void:
	var a:=OS.get_cmdline_user_args()
	if a.size()!=2 or not a[0].begins_with("/tmp/overdogs-c13-qa-reverse") or not a[1].begins_with("/tmp/overdogs-c13-qa-native-"):quit(2);return
	for n:int in [79,82]:
		var ok:=await reopen(n,str(a[0]),str(a[1]))
		if is_instance_valid(app):
			app._sound.stop();app._music.stop();app.queue_free();await create_timer(.7).timeout;await frames(15)
		if not ok:quit(1);return
	quit(0)
func unchanged(player:Dictionary,old:Dictionary)->bool:
	for k in ["rice","coins","stone","treats","shards","bag","dogs","team","meal","slots","claimed","dom_rescue"]:
		if not ck(JSON.parse_string(JSON.stringify(player.get(k,null)))==JSON.parse_string(JSON.stringify(old.get(k,null))),"altered "+k):return false
	return true
func reopen(n:int,dirs:String,authentic:String)->bool:
	var dir:=dirs.path_join(str(n));var file:=dir.path_join("save.json");var source:=authentic.path_join("after-%d.json"%n)
	var sha:=FileAccess.get_sha256(file)
	if not ck(sha.length()==64 and sha==FileAccess.get_sha256(source),"inputs no longer equal after old refusal"):return false
	var state:Dictionary=JSON.parse_string(JSON.parse_string(FileAccess.get_file_as_string(source)).body)
	app=MAIN.instantiate();app.save_directory=dir;app.playtest_enabled=false;app.today=func()->String:return "2026-12-27"
	root.size=Vector2i(320,568);root.add_child(app);await frames()
	if not ck(sha==FileAccess.get_sha256(file) and app.unsaved=="" and app.state.battles==int(state.battles) and app.player.state.claimed==n and app.player.owns_dom()==(n==82),"nonmutating native reopen "+str(n)):return false
	if not unchanged(app.player.state,state.player):return false
	var opening:String=app.screen_name
	if n==82:
		if not ck(opening=="reward" and app.screen.arrivals.has("dom") and not app.player.state.seen.has("story:dom"),"actual saved pending arrival"):return false
		var accept:Button=null
		for button:Button in app.screen.find_children("*","Button",true,false):
			if button.is_visible_in_tree() and button.text.begins_with("Đón "):accept=button;break
		if not await tap(accept):return false
		if app.screen_name=="reward" and not await tap(app.screen.home_button):return false
		if not ck(app.player.state.seen.has("story:dom"),"natural story acknowledgment persisted"):return false
	var next:=80 if n==79 else 82
	if not ck(app.screen_name=="home" and app.max_open_stage()==next and unchanged(app.player.state,state.player),"home frontier/economy after reopen"):return false
	if not await tap(app.screen.primary_button):return false
	var b:BS=app.battle
	if not ck(app.screen_name=="battle" and b!=null and b.stage.id==next and unchanged(app.player.state,state.player),"real home to setup no repair needed"):return false
	if not await tap(b.start_button):return false
	b.set_process(false)
	for i in 4000:
		if b.mode==BS.Mode.RESULT:break
		b._process(.25)
	if not ck(b.mode==BS.Mode.RESULT and b.sim.outcome=="won" and app.player.state.claimed==next and app.state.battles==int(state.battles)+1 and app.player.owns_dom()==(n==82) and app.player.state.dogs.size()==state.player.dogs.size(),"real win without manual repair or duplicate dog"):return false
	print("NEW_REOPEN old_claim=",n," old_unchanged=true SHA256=",sha," open=",opening," wallets_at_boot_and_setup_unchanged=true genuine_battle=",next," won_ticks=",b.sim.tick," claimed=",app.player.state.claimed," roster=",app.player.state.dogs.size()," dom=",app.player.owns_dom()," saved_SHA256=",FileAccess.get_sha256(file))
	return true
