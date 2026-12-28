extends SceneTree
## Detached selected rows + organic authored witness squads; not campaign settlement.
## Tests actual BattleScreen with natural fixed-delta 60Hz playback and real root framebuffer.
const Battle = preload("res://ui/battle_screen.gd")
const Supply = preload("res://ui/supply_display.gd")
var out_dir: String
var cases: Dictionary
var checks := 0
var fails := 0
var native := false
var frames: Array = []
var routes: Array = []

func _initialize()->void: run.call_deferred()

func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL CAPTURE: ",msg)
	return ok

func clean(v:Variant)->Variant:
	if v is float and v==floor(v):return int(v)
	if v is Dictionary:
		var result:Dictionary={}
		for k:Variant in v:result[k]=clean(v[k])
		return result
	if v is Array:
		return v.map(func(x:Variant):return clean(x))
	return v

func settle(n:=3):
	for i:int in n:await process_frame

func shot(tag:String,battle:Control,meta:Dictionary={}):
	var was:=battle.is_processing()
	battle.set_process(false)
	await settle(3)
	meta["file"]=tag+".png" if native else "NOT_RUN"
	meta["mode"]=battle.mode
	meta["tick"]=battle.sim.tick
	meta["display_tick"]=battle._supply_display_tick
	meta["serial"]=battle.board.supply_view.serial
	meta["pending"]=battle.board.supply_view.pending.duplicate(true)
	meta["intact"]=battle.board.supply_view.intact.duplicate(true)
	meta["hud"]=battle._clock_label.text
	meta["notice"]=battle._text_label.text
	meta["driver"]=DisplayServer.get_name()
	if native:
		await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image()
		var path:=out_dir.path_join(meta.file)
		ck(im.get_size()==root.size and not im.is_empty(),"actual framebuffer size")
		ck(im.save_png(path)==OK,"native png save "+tag)
		meta["sha256"]=FileAccess.get_sha256(path)
		print("FRAME ",tag," ",meta.sha256)
	frames.append(meta)
	battle.set_process(was)

func setup_case(row:Dictionary,cfg:Dictionary,cells:Array,lang:String,px:Vector2i,tag:String,speed:int,teach:bool):
	print("ROUTE ",tag," speed=",speed)
	root.size=px
	ck(OdLocale.change(lang)==OK,"locale")
	var host:=MarginContainer.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side:String in ["left","right","top","bottom"]:
		host.add_theme_constant_override("margin_"+side,8)
	root.add_child(host)
	var b:=Battle.new()
	host.add_child(b)
	var stage:=Progression.encounter_from_row(row)
	stage.tip=row.tip
	var party:Array[Dictionary]=[];party.assign(cfg.same_owned_squad)
	var form:Array[int]=[];form.assign(cells)
	var pm:int=cases.pm[int(row.id)-87]
	b.build(stage,form,party,pm,speed,host,teach)
	b.finish_loading()
	await settle(4)
	if not ck(b.sim!=null and b.mode==Battle.Mode.SETUP and not b.start_button.disabled and b.board.background.resource_path=="res://assets/bg/ground-vuon-den.webp" and b.board.supply_view.count()==3,"legal real native setup"):
		host.queue_free();await settle();return
	ck(b.sim.supply_raider_ids.size()==row.supply.raider_starts.size(),"actual designated IDs")
	ck(root.get_visible_rect().grow(1).encloses(b.start_button.get_global_rect()),"Start wholly visible "+str(b.start_button.get_global_rect()))
	ck(b.board.cell_px>26 and root.get_visible_rect().grow(1).encloses(b.board.get_global_rect()),"board wholly accessible")
	ck(b.board.supply_suggestion==(teach and 19 not in b.formation),"suggestion optional exact layout")
	ck(root.get_visible_rect().grow(1).encloses(b._clock_label.get_global_rect()) and b._clock_label.get_minimum_size().x<=b._clock_label.size.x+1,"objective count and clock fit")
	await shot(tag+"-setup",b)
	# Use the actual placement handler and verify blocked cells cannot mutate or emit an invalid form.
	var before:=b.formation.duplicate()
	var calls: Array=[]
	b.formation_changed.connect(func(values:Array[int]):calls.append(values.duplicate()))
	b.tap_cell(b.formation[0])
	b.tap_cell(24)
	ck(b.formation==before and calls.is_empty() and not b.start_button.disabled,"blocked supply cell cannot alter formation")
	b.tap_cell(b.formation[0])
	b.tap_cell(int(row.supply.raider_starts[0]))
	ck(b.board.card.visible and b.board._card_text.text.contains(Supply.adjacency()),"actual designated thief inspector")
	await settle()
	ck(root.get_visible_rect().grow(1).encloses(b.start_button.get_global_rect()),"inspect and Start still visible")
	await shot(tag+"-inspect",b)
	# Dismiss via tapping empty foe-half cell; never force selection.
	b.tap_cell(0)
	await settle()
	ck(b.formation==before,"inspector did not alter placement")
	# Real button input through root viewport.
	var at:=b.start_button.get_global_rect().get_center()
	var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.position=at;event.pressed=true
	root.push_input(event,true);event=event.duplicate();event.pressed=false;root.push_input(event,true)
	await settle()
	if not ck(b.mode==Battle.Mode.FIGHT,"native Start pointer entered real fight"):host.queue_free();await settle();return
	ck(not b.board.supply_suggestion,"teaching cue removed at Start")
	b.skip_intro()
	if not native: b.set_process(false)
	var serial:=0
	var viewed:Dictionary={}
	var did_pause:=false
	var max_frames:=25000
	for i:int in max_frames:
		if native: await process_frame
		else: b._process(1.0/60.0)
		if b.board.supply_view.serial!=serial:
			serial=b.board.supply_view.serial
			var k:=b.board.supply_view.last_kind
			if not viewed.has(k) or k=="supply_steal":
				var name:= k+"-"+str(serial)
				var expected:=b.board.supply_view.intact.values().count(true)
				ck(b._clock_label.text.contains(str(expected)+"/3"),"HUD observer count on actual event")
				ck(not b.board.supply_view.pending.is_empty() if k=="supply_warn" else true,"real pending marker")
				await shot(tag+"-"+name,b,{"actual_kind":k})
				viewed[k]=int(viewed.get(k,0))+1
			if not did_pause and k=="supply_warn":
				did_pause=true
				var t0:=b.sim.tick
				var serial0:int=b.board.supply_view.serial
				var p0:Dictionary=b.board.supply_view.pending.duplicate(true)
				var notice0:=b._text_label.text
				b.set_paused(true)
				if native: await settle(12)
				else:
					for _i:int in 12:b._process(1.0/60.0)
				ck(b.sim.tick==t0 and b.board.supply_view.serial==serial0 and b.board.supply_view.pending==p0 and b._text_label.text==notice0,"pause freezes actual pending state")
				await shot(tag+"-paused",b)
				b.set_paused(false)
		if b._queue.is_empty() and b.mode==Battle.Mode.FIGHT:
			ck(b.board.supply_view.mismatch(b.sim).is_empty(),"ordered supply state equals drained canonical events")
		if b.mode==Battle.Mode.RESULT:break
	if not ck(b.mode==Battle.Mode.RESULT,"actual terminal result"):host.queue_free();await settle();return
	var result:Dictionary=b.sim.result()
	ck(b.board.supply_view.mismatch(b.sim).is_empty(),"terminal displayed/canonical supply parity")
	ck(b.result_panel.reason_label.text==Supply.result_line(result,b.sim),"actual result reason "+result.reason)
	ck(root.get_visible_rect().grow(1).encloses(b.result_panel.home_button.get_global_rect()) and root.get_visible_rect().grow(1).encloses(b.result_panel.stats_button.get_global_rect()),"result CTA wholly visible")
	ck(root.get_visible_rect().grow(1).encloses(b.result_panel.reason_label.get_global_rect()) and b.result_panel.reason_label.get_minimum_size().y<=b.result_panel.reason_label.size.y+1,"full result reason in bounds")
	await shot(tag+"-result",b,{"result":result,"reason_text":b.result_panel.reason_label.text})
	print("DONE ",tag," ",result.reason," ",result.supply)
	routes.append({"tag":tag,"result":result,"events_seen":viewed,"paused":did_pause,"formation":before,"speed":speed,"locale":lang,"px":[px.x,px.y]})
	host.queue_free();await settle(4)

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or not OS.get_environment("XDG_DATA_HOME").get_file().begins_with("c15-design-run-"):
		printerr("explicit disposable profile & output + fixture required");quit(2);return
	out_dir=args[0];native=DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(out_dir)
	cases=clean(JSON.parse_string(FileAccess.get_file_as_string(args[1])))
	OdLocale.preference_path="user://c15-design-locale.cfg"
	var selected := OS.get_environment("C15_NATIVE_CASE")
	for cfg:Array in [["vi",Vector2i(320,568)],["en",Vector2i(320,568)],["vi",Vector2i(412,915)],["en",Vector2i(412,915)]]:
		var l:String=cfg[0];var sz:Vector2i=cfg[1];var tag:="%s-%d"%[l,sz.x]
		if not selected.is_empty() and tag!=selected: continue
		await setup_case(cases.rows[0],cases.profiles[1],[22,16,18,24,29],l,sz,tag+"-m87-fallback",1,true)
		await setup_case(cases.rows[0],cases.profiles[1],[15,17,16,25,21],l,sz,tag+"-m87-loss",4,true)
		await setup_case(cases.rows[0],cases.profiles[1],[29,17,16,25,21],l,sz,tag+"-m87-cancel",2 if tag in ["en-320","vi-412"] else 1,true)
		await setup_case(cases.rows[0],cases.profiles[1],[15,21,17,25,16],l,sz,tag+"-m87-win2",4,false)
		# Actual authored later stage default and exact mechanical context.
		for n:int in [88,89,90]:
			await setup_case(cases.rows[n-87],cases.profiles[0],[22,16,18,25,29],l,sz,tag+"-m%d-default"%n,4,false)
	ck(routes.size()==(7 if not selected.is_empty() else 28),"all detached actual native component routes")
	var f:=FileAccess.open(out_dir.path_join("report.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify({"native":native,"checks":checks,"fails":fails,"routes":routes,"frames":frames},"\t"));f.close()
	print("C15_DESIGN ",("ACTUAL_NATIVE" if native else "HEADLESS_PROBE_ONLY")," checks=",checks," fails=",fails," routes=",routes.size()," frames=",frames.size())
	quit(0 if fails==0 else 1)
