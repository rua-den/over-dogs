extends SceneTree
## Genuine earned M90 fixture -> actual native UI route; no user save.
const MAIN=preload("res://ui/main.tscn")
const BATTLE=preload("res://ui/battle_screen.gd")
const Gate=preload("res://ui/gate_display.gd")
const DAY="2026-12-27"
const WITNESS=[25,16,22,29,15] # Advisor actual P2 natural occupied+sole defer/cancel/close.
var app:Control
var out_dir:String
var fixture:String
var native:=false
var checks:=0
var failed:=0
var frames_out:Array=[]
var coverage:Dictionary={}
var routes:Array=[]
var setting:String
var locale:String
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failed+=1;printerr("FAIL C16-DESIGN: ",msg)
	return ok
func settle(n:=4):
	for i:int in n:await process_frame
func rect(r:Rect2)->Array:return [r.position.x,r.position.y,r.size.x,r.size.y]
func screen(name:String,meta:Dictionary={}):
	meta["file"]=name+".png" if native else "NOT_RUN"
	meta["size"]=[root.size.x,root.size.y];meta["driver"]=DisplayServer.get_name()
	await settle()
	if native:
		await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image();var path:=out_dir.path_join(meta.file)
		ck(not im.is_empty() and im.get_size()==root.size,"actual framebuffer dimensions")
		ck(im.save_png(path)==OK,"real framebuffer PNG")
		meta.sha256=FileAccess.get_sha256(path)
		print("FRAME ",meta.file," ",meta.sha256)
	frames_out.append(meta)
func screen_b(name:String,b:BATTLE,phase:String):
	var cells:Dictionary={}
	for c:int in [11,13,15,19]:
		cells[str(c)]={"rect":rect(Rect2(b.board.cell_position(c)+b.board.get_global_rect().position,Vector2.ONE*b.board.cell_px)),"accessible":b.board.cell_buttons[c].accessibility_name,"tooltip":b.board.cell_buttons[c].tooltip_text,"actors":b.board.tokens.filter(func(t):return t.shown_cell==c and t.shown_hp>0).map(func(t):return t.unit.id)}
	var meta={"phase":phase,"tick":b.sim.tick,"dispatched":b._seen_events-b._queue.size(),"speed":b.speed,"paused":b.paused,"gate":b.board.gate_view.state(),"serial":b.board.gate_view.serial,"footer":b._text_label.text,"header":b._clock_label.text,"header_name":b._clock_label.accessibility_name,"cell_px":b.board.cell_px,"markers":cells,"background":b.board.background.resource_path,"tokens":b.board.tokens.map(func(t):return {"id":t.unit.id,"cell":t.shown_cell,"hp":t.shown_hp,"facing":t.direction})}
	ck(meta.background=="res://assets/bg/ground-vuon-den.webp","exact same approved garden plate")
	ck(root.get_visible_rect().grow(1).encloses(b.back_button.get_global_rect()),"live Back fully visible")
	if b.mode==BATTLE.Mode.SETUP:
		ck(root.get_visible_rect().grow(1).encloses(b.start_button.get_global_rect()) and b.board.cell_px>=49.,"setup Start visible and board physical touch space")
	ck(meta.header_name==b.board.gate_view.accessible(),"actual header exact replica, not future sim")
	for c:int in [11,13,15,19]:
		ck(b.board.cell_buttons[c].accessibility_name==b.board.gate_view.cell_name(c),"cell accessibility equals rendered replica")
	await screen(name,meta)
func pointer(at:Vector2):
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=at;e.pressed=true
	root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true)
	await settle()
func tap(button:Button):
	await settle()
	if not ck(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and root.get_visible_rect().has_point(button.get_global_rect().get_center()),"real button reachable"):return
	await pointer(button.get_global_rect().get_center())
func cell(b:BATTLE,n:int):
	await pointer(b.board.get_global_rect().position+b.board.centre(n))
func mount(unread:bool,tag:String):
	if is_instance_valid(app):app.free();await settle()
	app=MAIN.instantiate()
	app.save_directory="user://c16-design-%s-%d"%[tag,OS.get_process_id()]
	var path:=ProjectSettings.globalize_path(app.save_directory)
	ck(not FileAccess.file_exists(path.path_join("save.json")),"isolated disposable profile")
	DirAccess.make_dir_recursive_absolute(path)
	ck(DirAccess.copy_absolute(fixture.path_join("unread.json" if unread else "save.json"),path.path_join("save.json"))==OK,"actual earned P2 M90 fixture")
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false;root.add_child(app);await settle()
	ck(app.player.state.claimed==90,"M90 earned prior state")
	ck(app.max_open_stage()==(90 if unread else 91),"authoritative optional accessibility")
	if unread:
		if not ck(app.screen_name=="reward","actual old cold-unread ending receipt-only route"):return
		await screen(setting+"-M90-unread-story",{"phase":"actual read story before opt-in"})
		await tap(app.screen.home_button)
		ck(app.screen_name=="home" and app.max_open_stage()==91,"saved actual acknowledgment")
	ck(app.screen_name=="home","actual Yard after acknowledgment/previously read")
	ck(app.screen.primary_button.text==OdLocale.text("Chơi lại màn %d",90),"Yard stays M90 replay; no auto continuation")
	ck(app.battle==null,"nothing autostarts")
func open_optional(tag:String,record:bool)->BATTLE:
	await tap(app.screen.map_button)
	if not ck(app.screen_name=="map" and app.screen.selected==90 and app.screen.chapter==15 and app.battle==null,"default Map90 retained"):return null
	var m:Control=app.screen
	var tab:Button
	for btn:Button in m.chapter_buttons:
		if int(btn.get_meta("chapter_id"))==16:tab=btn
	# Scroll reveal is actual production code. Verify whole optional tab center
	# lies in clipped horizontal scroll viewport, not merely root visible rect.
	if not ck(is_instance_valid(tab) and not tab.disabled and m.chapter_scroll.get_global_rect().has_point(tab.get_global_rect().get_center()),"optional adjacent tab actually discoverable"):return null
	if record:await screen(tag+"-map90",{"phase":"after saved closure, stage90 selected","tab":rect(tab.get_global_rect()),"scroll":rect(m.chapter_scroll.get_global_rect()),"accessible":tab.accessibility_name,"selected":m.selected})
	await tap(tab)
	if not ck(app.screen_name=="map" and m.selected==91 and m.chapter==16 and app.battle==null,"explicit optional tab selection only"):return null
	if record:await screen(tag+"-map91",{"phase":"explicit optional map selection, no fight","selected":m.selected})
	await tap(m.fight_button)
	var b:BATTLE=app.battle
	if not ck(b!=null and b.stage.id==91,"actual map Fight CTA opens M91 setup only"):return null
	b.finish_loading();await settle()
	b.set_process(false)
	if not ck(b.mode==BATTLE.Mode.SETUP and b.sim.outcome=="preview" and b.sim.tick==0 and b.board.gate_view.state()==b.sim.gate_state(),"actual nonpayable tick-zero preview"):return null
	return b
func arrange(b:BATTLE,target:Array):
	for i:int in target.size():
		if b.formation[i]==int(target[i]):continue
		await cell(b,b.formation[i]);await cell(b,int(target[i]))
		if not ck(b.formation[i]==int(target[i]),"real two taps choose legal placement %d"%i):return
	ck(Array(b.formation)==target,"actual final exact witness formation")
func expect_setup(b:BATTLE,side:int,tag:String,phase:String):
	ck(b.mode==BATTLE.Mode.SETUP and b.sim.outcome=="preview","setup remains nonpayable")
	ck(b.board.gate_view.state()=={"desired":side,"open":[side==0,side==1],"pending":-1,"initial":side},"true canonical setup route state")
	ck(b.board.gate_view.state()==b.sim.gate_state(),"gate preview exact")
	ck(b._text_label.text.contains(Gate.side_name(0)),"teaching uses authored left default even when right chosen")
	await screen_b(tag,b,phase)
func setup_choices(b:BATTLE,tag:String):
	var disk:=FileAccess.get_sha256(app.save_directory.path_join("save.json"))
	await expect_setup(b,0,tag+"-none","no plate; authored default left")
	await arrange(b,[19,16,18,25,29]);await expect_setup(b,1,tag+"-right","only right plate")
	await arrange(b,[19,15,18,25,29]);await expect_setup(b,0,tag+"-both","both plates; authored default left")
	await arrange(b,[22,15,18,25,29]);await expect_setup(b,0,tag+"-left","only left plate")
	await cell(b,13)
	ck(b.board.card.visible and b.board.gate_view.kind(1)=="closed","real closed gate inspector")
	await screen_b(tag+"-inspect-closed",b,"inspect real closed gate")
	await cell(b,19)
	ck(b.board.card.visible and b.formation==[22,15,18,25,29],"empty plate inspected without mutation")
	await screen_b(tag+"-inspect-plate",b,"inspect empty plate")
	ck(FileAccess.get_sha256(app.save_directory.path_join("save.json"))==disk,"setup exploration never persisted fallback or reward")
func consume_expected(expected:Dictionary,event:Dictionary)->Array:
	var kinds:Array=[]
	for e:Dictionary in event.effects:
		var k:=String(e.kind)
		if k not in Gate.EFFECTS:continue
		kinds.append(k+("-%d"%int(e.amount) if k=="gate_defer" else ""))
		var side:=Gate.GATES.find(int(e.from))
		match k:
			"gate_select":expected.desired=int(e.amount)
			"gate_open":expected.open[side]=true
			"gate_cancel_defer":expected.pending=-1
			"gate_defer":expected.pending=int(e.from)
			"gate_close":expected.open[side]=false;expected.pending=-1
	return kinds
func battle_run(b:BATTLE,speed:int,tag:String):
	var disk:=FileAccess.get_sha256(app.save_directory.path_join("save.json"))
	await arrange(b,WITNESS)
	ck(FileAccess.get_sha256(app.save_directory.path_join("save.json"))==disk,"witness setup edits local before Start")
	await tap(b.start_button)
	if not ck(b.mode==BATTLE.Mode.FIGHT and b.sim.outcome=="" and b.sim.tick==0 and Array(b.formation)==WITNESS,"actual Start builds fresh battle"):return
	b.skip_intro()
	await tap(b.speed_buttons[speed])
	ck(b.speed==speed,"actual requested speed")
	var expected:=b.board.gate_view.state()
	var seen:Dictionary={}
	var played:=0
	var serial:=0
	var paused_once:=false
	for i:int in 20000:
		b._process(.025)
		var count:=b._seen_events-b._queue.size()
		var kinds:Array=[]
		while played<count:
			var changes:=consume_expected(expected,b.sim.events[played]);serial+=changes.size();kinds.append_array(changes);played+=1
		ck(b.board.gate_view.state()==expected and b.board.gate_view.serial==serial and b.board.gate_view.fault=="","actual dispatched prefix exact, including multiple actors/tick %d"%b.sim.tick)
		if b._queue.is_empty():ck(b.board.gate_view.mismatch(b.sim)=="","drained actual sim parity")
		for k:String in kinds:
			coverage[k]=int(coverage.get(k,0))+1
			if not seen.has(k):
				seen[k]=true
				await screen_b(tag+"-"+k,b,"actual actor event "+k)
		if not paused_once and expected.pending>=0:
			paused_once=true
			await tap(b.pause_button)
			var before:=b.board.gate_view.state();var tick:=b.sim.tick;var left:=b._gate_notice_left
			b._process(.25)
			ck(b.paused and b.sim.tick==tick and b._gate_notice_left==left and b.board.gate_view.state()==before,"actual pause keeps presentation/sim unchanged")
			await screen_b(tag+"-paused-pending",b,"actual pause pending, still both open")
			await tap(b.pause_button)
		if b.mode==BATTLE.Mode.RESULT or b.mode==BATTLE.Mode.ENDING:break
	ck(seen.has_all(["gate_select","gate_open","gate_defer-0","gate_defer-1","gate_cancel_defer","gate_close"]) and paused_once,"natural actual occupied and sole pending, cancel, close, all speed "+str(speed))
	routes.append({"speed":speed,"seen":seen,"events":played,"gate_effects":serial,"tick":b.sim.tick,"outcome":b.sim.outcome})
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<3 or not OS.get_environment("XDG_DATA_HOME").get_file().begins_with("c16-design-"):
		printerr("Explicit isolated profile required");quit(2);return
	out_dir=args[0];fixture=args[1];setting=args[2];native=DisplayServer.get_name()!="headless"
	locale="vi" if setting.begins_with("vi") else "en"
	root.size=Vector2i(320,568) if setting.ends_with("320") else Vector2i(412,915)
	DirAccess.make_dir_recursive_absolute(out_dir);OdLocale.preference_path="user://c16-design-locale.cfg"
	ck(OdLocale.change(locale)==OK,"actual locale")
	for speed:int in [1,2,4]:
		if "--quick" in args and speed!=1:break
		var tag:=setting+"-x%d"%speed
		await mount(speed==1,tag)
		var b:=await open_optional(tag,speed==1)
		if b==null:break
		if speed==1:await setup_choices(b,tag)
		await battle_run(b,speed,tag)
		app.free();app=null;await settle()
	ck(routes.size()==(1 if "--quick" in args else 3),"all requested routes completed")
	var f:=FileAccess.open(out_dir.path_join("report.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify({"native":native,"setting":setting,"checks":checks,"failed":failed,"coverage":coverage,"routes":routes,"frames":frames_out},"\t"));f.close()
	print("C16-DESIGN ",("ACTUAL_NATIVE" if native else "PROBE")," checks=",checks," failed=",failed," routes=",routes.size()," screens=",frames_out.size()," coverage=",coverage)
	quit(0 if failed==0 else 1)
