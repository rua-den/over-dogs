extends SceneTree
## Independent visual QA only. MainScene + actual X11 GLS framebuffer; disposable synthetic early-game saves only.
const MAIN := preload("res://ui/main.tscn")
const DAY := "2026-12-28"
var app: Control
var out: String
var kind: String
var checks := 0
var errors := 0
var frames: Array = []
func _initialize(): run.call_deferred()
func settle(n:=5):
	for i in n: await process_frame
func ck(ok: bool, msg: String) -> bool:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL DESIGN: "+msg)
	return ok
func wire(r: Rect2) -> Array:
	return [r.position.x,r.position.y,r.size.x,r.size.y]
func phys(c: Control) -> Rect2:
	return root.get_final_transform() * c.get_global_rect()
func shot(label: String, meta: Dictionary):
	await settle(2)
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if not ck(im!=null and im.get_size()==root.size, "actual framebuffer dimensions "+label): return
	var colors: Dictionary = {}
	for y:int in range(0,im.get_height(),11):
		for x:int in range(0,im.get_width(),11):
			colors[im.get_pixel(x,y).to_rgba32()]=true
	if not ck(colors.size()>32,"nonblank pixels "+label): return
	var path:=out.path_join(label+".png")
	if not ck(im.save_png(path)==OK,"write "+label): return
	meta["frame"]=label+".png"; meta["frame_sha256"]=FileAccess.get_sha256(path)
	meta["physical"]=[root.size.x,root.size.y]; meta["logical"]=wire(root.get_visible_rect())
	meta["locale"]=OdLocale.language; meta["color_samples"]=colors.size()
	frames.append(meta)
	print("ACTUAL FRAME ",label," ",meta.frame_sha256)
func tap(b: Button) -> bool:
	if not ck(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled, "real enabled button"):return false
	var parent:=b.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer: parent.ensure_control_visible(b)
		parent=parent.get_parent()
	await settle()
	var at:=b.get_global_rect().get_center()
	if not ck(root.get_visible_rect().has_point(at), "button center inside viewport "+str(b.name)):return false
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT;press.position=at;press.pressed=true
	root.push_input(press,true);await settle(1)
	var release:=press.duplicate() as InputEventMouseButton
	release.pressed=false;root.push_input(release,true);await settle()
	return true
func mount(claimed:int, suffix:String) -> bool:
	if is_instance_valid(app): app.free();await settle(2)
	var data:Dictionary=SaveStore.default_state()
	var p:=Player.new(data.player,func():return DAY)
	p.set_dog_name("Vàng")
	for stage in range(1,claimed+1):
		if not ck(p.claim_stage(stage).ok,"disposable early profile fixture "+str(stage)):return false
	for id:String in p.unseen_stories():p.see("story:"+id)
	for closing:Dictionary in p.unseen_epilogues():p.see("epilogue:"+str(closing.id))
	p.state.sound=false
	app=MAIN.instantiate()
	app.save_directory="user://formation-design-"+suffix
	if not ck(not FileAccess.file_exists(app.save_directory.path_join("save.json")) and SaveStore.new(app.save_directory).save_state(data)==OK, "new isolated test save"):return false
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false
	root.add_child(app);await settle()
	return ck(app.screen_name=="home" and app.screen.team_button!=null,"real Yard ready")
func readonly_ledger() -> String:
	return FileAccess.get_sha256(app.save_directory.path_join("save.json"))
func stats(t:Control) -> Dictionary:
	var m:Dictionary={"screen":app.screen_name,"picked":t.picked.duplicate(),"canonical":app.state.formation.duplicate(),"roster":{},"cta":wire(phys(t.primary_button)), "back":wire(phys(t.back_button))}
	for id in t.dog_buttons:
		var dog:Button=t.dog_buttons[id]
		m.roster[id]=wire(phys(dog))
	if kind=="after":
		m["draft"]=t.cells.duplicate();m["positions"]={}
		for cell in t.board_cells:
			var b:Button=t.board_cells[cell]
			m.positions[str(cell)]={"player":t.dog_at(cell),"box":wire(phys(b)),"accessible":b.accessibility_name,"blocked":b.disabled}
	return m
func board_assert(t:Control):
	if not ck(t.find_child("FormationBoard",true,false)!=null and t.board_cells.size()==15,"visible fifteen-cell own-side board"):return
	var seen:Dictionary={}
	for cell in range(15,30):
		var b:Button=t.board_cells.get(cell)
		if not ck(is_instance_valid(b) and b.is_visible_in_tree(),"real visible grid cell "+str(cell)):continue
		var at:=phys(b)
		ck(Rect2(Vector2.ZERO,Vector2(root.size)).grow(1.0).encloses(at),"all cells entirely in first fold "+str(cell))
		ck(at.size.x>=43.9 and at.size.y>=43.9,"physical 44px fingertip target "+str(cell)+" "+str(at))
		ck(not b.accessibility_name.strip_edges().is_empty(),"accessible cell "+str(cell))
		var id:String=str(t.dog_at(cell))
		if id!="":
			ck(not seen.has(id),"no duplicate portrait on board")
			seen[id]=true
	ck(seen.size()==5,"all five actual owned/guest actors visible")
	ck(not phys(t.primary_button).intersects(phys(t.board_cells[29])),"fixed Save clear of board")
func route(lang:String,sz:Vector2i,n:int):
	root.size=sz;await settle()
	if not ck(OdLocale.change(lang)==OK and OdLocale.language==lang,"actual locale "+lang):return
	var tag:="%s-%d-%d-%d"%[lang,sz.x,sz.y,n]
	if not await mount(n,tag):return
	var original_team:Array=app.state.player.team.duplicate()
	var original:Array=app.state.formation.duplicate()
	var stage:int=app.max_open_stage()
	var original_roster:Array=app.player.team_for_stage(stage).duplicate()
	if not await tap(app.screen.team_button) or not ck(app.screen_name=="team","Yard→Team"):return
	var t:Control=app.screen
	if kind=="before":
		ck(t.find_child("FormationBoard",true,false)==null,"old Team has no formation board")
	else: board_assert(t)
	await shot(tag+"-team",stats(t))
	var bytes:=readonly_ledger()
	if kind=="before":
		var focus:String=str(original_team[-1])
		if not await tap(t.dog_buttons[focus]):return
		ck(t.picked==original_team and app.state.formation==original,"old owned<=5 tile only focus")
		await shot(tag+"-selected",stats(t))
	else:
		var source:int=original[0]
		var target:=-1
		for cell:int in [20,21,23,24,27,17,15,19,26,28]:
			if not original.has(cell) and not t.board_cells[cell].disabled:
				target=cell;break
		if not ck(target>=15,"real legal empty ally cell"):return
		if not await tap(t.board_cells[source]) or not await tap(t.board_cells[target]):return
		if not ck(t.cells[0]==target and t.dog_at(target)==original_team[0],"actual input moved original dog"):return
		ck(app.state.formation==original and readonly_ledger()==bytes,"draft is not persisted")
		await shot(tag+"-selected",stats(t))
		if not await tap(t.back_button) or not ck(app.screen_name=="home","Back to Yard cancels"):return
		ck(app.state.formation==original and app.state.player.team==original_team,"Back discarded move")
		if not await tap(app.screen.team_button):return
		t=app.screen
		if not ck(t.cells==original,"draft resets to saved"):return
		if not await tap(t.board_cells[source]) or not await tap(t.board_cells[target]):return
		original[0]=target
	if not await tap(t.primary_button) or not ck(app.screen_name=="home","Save to Yard"):return
	if not ck(app.state.formation==original and app.state.player.team==original_team,"saved exact canonical placement and identities"):return
	# Opening actual battle via open_stage; UI button routes tested separately.
	app.open_stage(stage);await settle()
	if not ck(app.screen_name=="battle" and app.battle!=null,"actual campaign setup"):return
	var b:Control=app.battle
	var ids:Array=[]
	for u:Dictionary in b.squad:ids.append(u.id)
	ck(ids==original_roster and b.formation==original.slice(0,ids.size()),"same identities and saved cells on battle")
	await shot(tag+"-battle",{"stage":stage,"team":ids,"cells":b.formation.duplicate(),"screen":"battle setup","board":wire(phys(b.board))})
func run():
	var args:=OS.get_cmdline_user_args()
	var h:=OS.get_environment("XDG_DATA_HOME")
	if args.size()!=2 or not args[0].is_absolute_path() or args[1] not in ["before","after"] or not h.get_file().begins_with("formation-design-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or DisplayServer.get_name()!="X11":
		printerr("FAIL DESIGN: invalid args/profile/driver ",DisplayServer.get_name());quit(2);return
	out=args[0]; kind=args[1]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:quit(2);return
	OdLocale.preference_path="user://formation-design-locale.cfg"
	for cfg:Array in [["vi",Vector2i(320,568),4],["en",Vector2i(412,915),4],["vi",Vector2i(412,915),1],["en",Vector2i(320,568),1],["vi",Vector2i(1872,1079),4]]:
		await route(cfg[0],cfg[1],cfg[2])
	if is_instance_valid(app):app.free();await settle(2)
	ck(frames.size()==15,"five real routes: first fold, focused draft, actual Battle")
	var f:=FileAccess.open(out.path_join("visual.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"kind":kind,"checks":checks,"failures":errors,"display":DisplayServer.get_name(),"frames":frames,"test_profile":"synthetic early claims via Player, no user data; screenshot and UI inputs from unmodified MainScene"}, "\t"));f.close()
	else:errors+=1
	print("FORMATION DESIGN ACTUAL_NATIVE kind=",kind," checks=",checks," failures=",errors," frames=",frames.size())
	quit(0 if errors==0 else 1)
