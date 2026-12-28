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
func dispose_app():
	if not is_instance_valid(app):return
	for node:Node in app.find_children("*","AudioStreamPlayer",true,false):
		node.stop()
		node.stream=null
	await create_timer(0.1,true,false,true).timeout
	app.free()
	await settle(2)
func mount(claimed:int, suffix:String) -> bool:
	await dispose_app()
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
func late_pack():
	# Existing earned M90 test fixture, not an owner's save and not a newly earned playthrough.
	root.size=Vector2i(320,568);await settle()
	if not ck(OdLocale.change("vi")==OK,"VN bench review"):return
	await dispose_app()
	app=MAIN.instantiate();app.save_directory="user://formation-design-earned-m90"
	var src:="res://tests/fixtures/c16-pilot/2/save.json"
	if not ck(FileAccess.get_sha256(src)=="91331f66a987ad1e613defd42e6c6a551c35865d26e9a4fdb832e9519764f1bd","actual earned fixture pin"):return
	if not ck(DirAccess.make_dir_recursive_absolute(app.save_directory)==OK and DirAccess.copy_absolute(ProjectSettings.globalize_path(src),ProjectSettings.globalize_path(app.save_directory.path_join("save.json")))==OK,"disposable copy"):return
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false;root.add_child(app);await settle()
	if not ck(app.screen_name=="home" and app.state.player.claimed==90 and app.state.player.dogs.size()==11,"earned 11-dog Yard"):return
	if not await tap(app.screen.team_button):return
	var t:Control=app.screen
	board_assert(t)
	var visibleRect:=Rect2(Vector2.ZERO,Vector2(root.size))
	var farthest:Button
	var chosen:=""
	for id:String in t.dog_buttons:
		if id in t.picked:continue
		var b:Button=t.dog_buttons[id]
		if farthest==null or phys(b).position.y>phys(farthest).position.y:
			farthest=b;chosen=id
	if not ck(farthest!=null and phys(farthest).position.y>phys(t.board_cells[29]).end.y,"real distant reserve in long roster"):return
	if not await tap(farthest):return
	var source:=int(t.cells[0])
	if not ck(visibleRect.grow(1.0).encloses(phys(t.board_cells[source])),"chosen reserve: old position still fully visible at 320"):return
	var m:=stats(t);m["selected_reserve"]=chosen;m["scrolling_long_roster"]=true
	await shot("vi-320-568-earned11-reserve",m)
	if not await tap(t.board_cells[source]):return
	if not ck(t.picked[0]==chosen and t.dog_at(source)==chosen,"new reserve replaces old position with one tap"):return
	m=stats(t);m["selected_reserve"]=chosen
	await shot("vi-320-568-earned11-applied",m)
var fit_samples:Array=[]
var fit_mode:bool=false
func full_roster():
	# Structural visual stress as in test_ui_roster.gd, not a claim of earning all 13 on this run.
	if not await mount(4,"all13-body-stress"):return
	for d:Dictionary in GameData.dogs():
		if not app.player.state.dogs.has(d.id):
			app.player.state.dogs[d.id]=Player._new_dog(1)
	if not ck(app.player.state.dogs.size()==13,"13 authored identities in disposable visual fixture"):return
	if not await tap(app.screen.team_button):return
	var t:Control=app.screen
	for d:Dictionary in GameData.dogs():
		var id:String=d.id
		var cell:int=t.cells[0]
		if t.picked.has(id):
			cell=t.cells[t.picked.find(id)]
		else:
			if not await tap(t.dog_buttons[id]) or not await tap(t.board_cells[cell]):return
		if not ck(t.dog_at(cell)==id,"placed canonical dog on real board "+id):return
		await fit_identity(t,cell,id,false)
	# A second real early save uses actual loan rules; all three real guests are checked,
	# including Milo under its badge compared against its owned sample.
	if not await mount(1,"loan-body-stress"):return
	if not await tap(app.screen.team_button):return
	t=app.screen
	for id:String in app.player.team_for_stage(2):
		if app.player.state.dogs.has(id):continue
		var found:=-1
		for cell:int in t.board_cells:
			if t.dog_at(cell)==id:found=cell
		if not ck(found>=15,"real guest found "+id):return
		await fit_identity(t,found,id,true)

func fit_identity(t:Control,cell:int,id:String,is_loan:bool):
	var slot:Button=t.board_cells[cell]
	var token:Control=slot.get_node_or_null(("Loan_" if is_loan else "Token_")+id)
	if not ck(token!=null,"actual product occupied token "+id):return
	var dog:Control
	for ch:Node in token.get_children():
		if ch.has_method("_draw_plan"):dog=ch;break
	if not ck(dog!=null and dog.facing=="up" and dog.art==GameData.dog(id).art,"real authored/pivot asset "+id):return
	var badge:TextureRect=token.get_node_or_null("LoanBadge") as TextureRect
	if not ck((badge!=null)==is_loan,"real loan badge distinction "+id):return
	dog.animate=false;dog._ms=0.0
	var clip:Dictionary=dog._clip()
	var atlas:Image=clip.texture.get_image()
	if atlas.is_compressed() and not ck(atlas.decompress()==OK,"decompress authored native pixels"):return
	var icon_im:Image
	if is_loan:
		icon_im=badge.texture.get_image()
		if icon_im.is_compressed() and not ck(icon_im.decompress()==OK,"badge imported RGBA"):return
	for f:int in clip.ms.size():
		dog.frame_offset=f;dog.queue_redraw();await settle(2);await RenderingServer.frame_post_draw
		var plan:Dictionary=dog._draw_plan()
		var reg:=Rect2i(plan.region)
		var alpha_image:=atlas.get_region(reg)
		var silhouette:=alpha_image.get_used_rect()
		if not ck(silhouette.has_area() and reg.position.x==f*int(clip.cell),"all real facing atlas columns "+id):return
		var tr:Transform2D=root.get_final_transform()*dog.get_global_transform()
		var dst:Rect2=plan.target
		var localbody:=Rect2(dst.position+Vector2(silhouette.position)*dst.size/Vector2(reg.size),Vector2(silhouette.size)*dst.size/Vector2(reg.size))
		var body:Rect2=tr*localbody
		var area:=phys(slot)
		var left:=body.position.x-area.position.x
		var top:=body.position.y-area.position.y
		var right:=area.end.x-body.end.x
		var bottom:=area.end.y-body.end.y
		var minpad:=minf(minf(left,right),minf(top,bottom))
		var frame:=root.get_texture().get_image()
		var cuti:=Rect2i(Vector2i(area.position.ceil()),Vector2i(area.end.floor())-Vector2i(area.position.ceil()))
		var raw:=frame.get_region(cuti)
		var label:=("loan-" if is_loan else "owned-")+id+"-"+str(f)
		var jpg_path:=out.path_join("fit-"+label+".png")
		if not ck(raw.save_png(jpg_path)==OK,"genuine untouched occupied-cell framebuffer crop"):return
		# Compare the same real control with its DogView hidden; only witnesses, not published as art.
		dog.hide();await settle(2);await RenderingServer.frame_post_draw
		var ground:=root.get_texture().get_image().get_region(cuti)
		dog.show();await settle(1)
		var pixel_n:=0
		var changed:=Rect2i();var overlap:=0
		var iconrect:Rect2=phys(badge) if is_loan else Rect2()
		var sc:Vector2=Vector2.ZERO
		if is_loan:
			var fac:=minf(iconrect.size.x/icon_im.get_width(),iconrect.size.y/icon_im.get_height())
			sc=Vector2(icon_im.get_size())*fac
			iconrect=Rect2(iconrect.get_center()-sc*0.5,sc)
		for y:int in raw.get_height():
			for x:int in raw.get_width():
				var loc:=Vector2i(x,y)
				if raw.get_pixelv(loc).to_rgba32()!=ground.get_pixelv(loc).to_rgba32():
					changed=Rect2i(loc,Vector2i.ONE) if pixel_n==0 else changed.merge(Rect2i(loc,Vector2i.ONE))
					pixel_n+=1
				if not is_loan:continue
				var pp:=Vector2(cuti.position+loc)+Vector2(0.5,0.5)
				if not body.has_point(pp) or not iconrect.has_point(pp):continue
				var uv:=Vector2i(((tr.affine_inverse()*pp-dst.position)*Vector2(reg.size)/dst.size).floor())
				var iv:=Vector2i(((pp-iconrect.position)*Vector2(icon_im.get_size())/iconrect.size).floor())
				if Rect2i(Vector2i.ZERO,reg.size).has_point(uv) and Rect2i(Vector2i.ZERO,icon_im.get_size()).has_point(iv) and alpha_image.get_pixelv(uv).a>=0.2 and icon_im.get_pixelv(iv).a>=0.2:overlap+=1
		ck(pixel_n>40,"real visible pixels in actual occupied cell "+label)
		if fit_mode:ck(minpad>=0.90,"nontransparent atlas/pivot clears all bounds "+label+" pad="+str(minpad))
		if fit_mode:ck(overlap==0,"opaque physical loan badge does not cover dog's actual pixels "+label+" overlap="+str(overlap))
		fit_samples.append({"case":label,"head_margin_px":top,"minimum_margin_px":minpad,"draw_bounds":wire(body),"slot":wire(area),"changed_bounds_xywh":[changed.position.x,changed.position.y,changed.size.x,changed.size.y],"changed_px":pixel_n,"badge_overlap_px":overlap,"file":jpg_path.get_file(),"png_sha256":FileAccess.get_sha256(jpg_path)})
		print("FIT ",label," margins=",left,",",top,",",right,",",bottom," witness=",pixel_n," badge=",overlap)
func run():
	var args:=OS.get_cmdline_user_args()
	var h:=OS.get_environment("XDG_DATA_HOME")
	if args.size()!=3 or not args[0].is_absolute_path() or args[1] not in ["before","after"] or not h.get_file().begins_with("formation-design-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or DisplayServer.get_name()!="X11":
		printerr("FAIL DESIGN: invalid args/profile/driver ",DisplayServer.get_name());quit(2);return
	out=args[0]; kind=args[1];fit_mode=args[2]!="52c967a42db3936f3cdf9be3ef21d2cd45e43461"
	if DirAccess.make_dir_recursive_absolute(out)!=OK:quit(2);return
	OdLocale.preference_path="user://formation-design-locale.cfg"
	for cfg:Array in [["vi",Vector2i(320,568),4],["en",Vector2i(412,915),4],["vi",Vector2i(412,915),1],["en",Vector2i(320,568),1],["vi",Vector2i(1872,1079),4]]:
		await route(cfg[0],cfg[1],cfg[2])
	if kind=="after":
		await late_pack()
		await full_roster()
		ck(fit_samples.size()==32,"13 owned +3 authentic borrowed x2 idle phases")
	await dispose_app()
	ck(frames.size()==(17 if kind=="after" else 15),"five real routes: first fold, focused draft, actual Battle")
	var f:=FileAccess.open(out.path_join("visual.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"kind":kind,"require_all_fit":fit_mode,"fit_samples":fit_samples,"checks":checks,"failures":errors,"display":DisplayServer.get_name(),"frames":frames,"test_profile":"early test profiles use synthetic Player claims; the long-roster case is the pinned earned M90 test fixture; no user data. Unmodified native MainScene."}, "\t"));f.close()
	else:errors+=1
	print("FORMATION DESIGN ACTUAL_NATIVE kind=",kind," checks=",checks," failures=",errors," frames=",frames.size())
	quit(0 if errors==0 else 1)
