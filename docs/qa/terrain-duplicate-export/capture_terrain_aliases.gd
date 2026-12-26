extends SceneTree
## Actual native Map→Board user input, paired baseline/candidate captures.
## A private missing-resource fixture changes only the current Map metadata copy.
const MAIN=preload("res://ui/main.tscn")
const BATTLE=preload("res://ui/battle_screen.gd")
const Pacing=preload("res://tools/balance/pacing.gd")
const STAGES=[1,10,11,20]
const DAY="2026-12-26"
const PREFIX="res://assets/bg/"
const CANON=["ground-ngo-tre","ground-bo-muong"]
var app:Control
var mode:String
var out:String
var test_dir:String
var checks:=0
var failed:=0
var probe:=false
var frames_out:Array=[]
var routes:Array=[]
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failed+=1;printerr("FAIL TERRAIN CAPTURE ",msg)
	return ok
func settle(n:=5):
	for i:int in n:await process_frame
func wire(r:Rect2)->Array:return [r.position.x,r.position.y,r.size.x,r.size.y]
func texture_hash(t:Texture2D)->String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(t.get_image().get_data());return h.finish().hex_encode()
func tap(b:Button)->bool:
	if not ck(is_instance_valid(b),"actual reachable Button missing"):return false
	var parent:=b.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer:parent.ensure_control_visible(b)
		parent=parent.get_parent()
	await settle()
	var point:=b.get_global_rect().get_center()
	if not ck(b.is_visible_in_tree() and not b.disabled and root.get_visible_rect().has_point(point),"actual accessible pointer "+str(b.name)+str(b.get_global_rect())):return false
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=point;e.pressed=true
	root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true);await settle()
	return true
func snap(file:String,meta:Dictionary)->bool:
	meta["file"]=file+".png";meta["physical_px"]=[root.size.x,root.size.y];meta["driver"]=DisplayServer.get_name()
	if probe:
		meta["file"]="NOT_RUN";meta["sha256"]="NOT_RUN";frames_out.append(meta);print("PROBE ",file);return true
	await settle(2);await RenderingServer.frame_post_draw
	var t:=root.get_texture()
	if not ck(t!=null,"actual viewport"):return false
	var im:=t.get_image()
	if not ck(im!=null and im.get_size()==root.size and not im.is_empty(),"actual framebuffer dimensions"):return false
	var colors:Dictionary={}
	for y:int in range(0,im.get_height(),8):
		for x:int in range(0,im.get_width(),8):colors[im.get_pixel(x,y).to_rgba32()]=true
	if not ck(colors.size()>24,"nonblank actual RGB"):return false
	var p:=out.path_join(meta.file)
	if not ck(im.save_png(p)==OK,"actual PNG"):return false
	meta["sha256"]=FileAccess.get_sha256(p);meta["sampled_colors"]=colors.size()
	frames_out.append(meta);print("FRAME ",meta.file," ",meta.sha256);return true
func fixture(n:int)->Dictionary:
	var s:=SaveStore.default_state();var p:=Player.new(s.player,func():return DAY)
	p.claim_daily()
	for k:int in range(1,n):
		Pacing.spend(p,{})
		ck(p.claim_stage(k).ok,"canonical valid prior claim "+str(k))
		for e:Dictionary in p.unseen_epilogues():p.see("epilogue:"+e.id)
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.name=GameData.dog(p.starter_id()).name;p.state.imported=true;p.state.sound=false;p.refresh_day()
	s.speed=1
	return s
func mount(s:Dictionary,tag:String):
	if is_instance_valid(app):app.free();await settle(2)
	app=MAIN.instantiate();test_dir="user://terrain-alias-capture-%d-%s"%[OS.get_process_id(),tag];app.save_directory=test_dir
	ck(not FileAccess.file_exists(test_dir.path_join("save.json")) and SaveStore.new(test_dir).save_state(s)==OK,"unique isolated profile")
	app.today=func():return DAY;app.playtest_enabled=false;app.bench_enabled=false
	root.add_child(app);await settle()
	ck(app.screen_name==("intro" if int(s.player.claimed)==0 else "home"),"actual Intro or Home for saved progress")
func map_path(chapter:int)->String:
	return PREFIX+("map-%d.webp"%chapter if mode=="baseline" else String(CANON[chapter-1])+".webp")
func map_meta(m:Control,n:int,lang:String,phase:String)->Dictionary:
	var t:Texture2D=m._field.texture
	return {"stage":n,"lang":lang,"phase":phase,"chapter":m.chapter,"loaded_path":t.resource_path,"decoded_texture_sha256":texture_hash(t),"tex_size":[t.get_width(),t.get_height()],"mipmaps":t.get_image().has_mipmaps(),"tint":m._field.modulate.to_html(),"field":wire(m._field.get_global_rect()),"map_window":wire(m._map_window.get_global_rect()),"filter":m._field.texture_filter,"stretch":m._field.stretch_mode,"scroll":m.trail_scroll.scroll_vertical,"cta":wire(m.fight_button.get_global_rect()),"route_status":m.route_status.text,"selected":m.selected,"lesson":m.lesson}
func route(n:int,lang:String,px:Vector2i):
	root.size=px;await settle()
	if not ck(OdLocale.change(lang)==OK and OdLocale.language==lang and TranslationServer.get_locale()==lang,"requested locale"):return
	var tag:="%s-%dx%d-m%d"%[lang,px.x,px.y,n]
	await mount(fixture(n),tag)
	# M1 resumes the named but not fed intro. Feed through the real button,
	# then use step 3's actual tutorial CTA. Snapshot after legitimate feed save.
	if n==1:
		if not ck(app.screen_name=="intro" and app.screen.step==1,"actual named intro starts at feeding"):return
		if not await tap(app.screen.primary_button):return
		if not ck(app.screen.step==2 and app.player.state.seen.has("fed"),"real feed moves intro to lesson Map CTA"):return
	var catalog_before:=JSON.stringify(GameData.data()).sha256_text()
	var before:=JSON.stringify(app.state).sha256_text();var disk:=FileAccess.get_sha256(test_dir.path_join("save.json"))
	if not await tap(app.screen.primary_button if n==1 else app.screen.map_button):return
	if not ck(app.screen_name=="map","actual Intro/Home→Map"):return
	var m:Control=app.screen
	var chapter:int=GameData.stage(n).chapter
	if m.chapter!=chapter:
		var tab:Button
		for b:Button in m.chapter_buttons:
			if int(b.get_meta("chapter_id"))==chapter:tab=b;break
		if not await tap(tab):return
	if not await tap(m.stage_buttons.get(n)):return
	if not ck(m.selected==n and m.chapter==chapter and m._field.texture.resource_path==map_path(chapter),"actual selected stage + correct exact Map resource"):return
	if not ck(m._field.get_global_rect().grow(1).encloses(m._map_window.get_global_rect()) and is_equal_approx(m._field.size.x,m._map_window.size.x) and is_equal_approx(m._field.size.y,m._map_window.size.y*1.48) and m._field.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS and m._field.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED and root.get_visible_rect().grow(1).encloses(m.fight_button.get_global_rect()),"same field coverage/sampling and full visible CTA"):return
	# Controlled capture keeps native map's air-effect clock fixed, same both sources.
	m.set_process(false);m._elapsed=0.0;m._air.queue_redraw();await settle()
	await snap(tag+"-map",map_meta(m,n,lang,"map"))
	if n==11:
		var original_meta:Dictionary=m._chapters[chapter]
		var private_copy:=original_meta.duplicate(true);private_copy["map_art"]="res://assets/bg/__qa_nonexistent_terrain__.webp"
		m._chapters[chapter]=private_copy;m._show_chapter();await settle()
		if not ck(m._field.texture.resource_path==map_path(2) and m.route_status.is_visible_in_tree() and m.route_status.text.contains(OdLocale.text(" · Nền tạm")),"true explicit missing path canonical temporary label"):return
		await snap(tag+"-fallback",map_meta(m,n,lang,"fallback"))
		m._chapters[chapter]=original_meta;m._show_chapter();await settle()
		if not ck(m._field.texture.resource_path==map_path(chapter),"restored unmodified authored chapter"):return
	if not ck(JSON.stringify(GameData.data()).sha256_text()==catalog_before and JSON.stringify(app.state).sha256_text()==before and FileAccess.get_sha256(test_dir.path_join("save.json"))==disk,"map/fallback did not mutate catalog or save"):return
	if not await tap(m.fight_button):return
	var battle:BATTLE=app.battle
	if not ck(battle!=null and battle.stage.id==n,"actual map CTA opens correct native stage"):return
	battle.finish_loading();battle.set_process(false);await settle()
	var board:Control=battle.board
	var expected:=PREFIX+String(CANON[chapter-1])+".webp"
	if not ck(battle.mode==BATTLE.Mode.SETUP and board.background.resource_path==expected and board.tokens.size()==battle.sim.units.size() and battle.sim.tick==0 and root.get_visible_rect().grow(1).encloses(battle.start_button.get_global_rect()),"actual setup Board and canonical terrain with real units/start"):return
	await snap(tag+"-board",{"stage":n,"lang":lang,"phase":"setup","loaded_path":board.background.resource_path,"decoded_texture_sha256":texture_hash(board.background),"tex_size":[board.background.get_width(),board.background.get_height()],"mipmaps":board.background.get_image().has_mipmaps(),"board_rect":wire(board.get_global_rect()),"cell_px":board.cell_px,"start":wire(battle.start_button.get_global_rect()),"bound_foes":battle.sim.units.filter(func(u):return u.is_foe).map(func(u):return {"roster":u.roster_id,"cell":u.cell,"hp":u.hp}),"tick":battle.sim.tick})
	routes.append({"stage":n,"lang":lang,"px":[px.x,px.y],"actual_node":true,"actual_cta":true,"board_setup":true,"fallback":n==11})
	app.free();app=null;await settle()
func run():
	var args:=OS.get_cmdline_user_args();probe="--checks-only" in args;var home:=OS.get_environment("XDG_DATA_HOME")
	if args.size()<2 or not args[0].is_absolute_path() or args[1] not in ["baseline","candidate"] or home.is_empty() or not home.contains("terrain-alias-capture") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or (DisplayServer.get_name()=="headless")!=probe:
		printerr("FAIL TERRAIN CAPTURE separate profile and native renderer/checks-only needed");quit(2);return
	out=args[0];mode=args[1]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:quit(2);return
	OdLocale.preference_path="user://terrain-alias-locale.cfg"
	for cfg:Array in [["vi",Vector2i(320,568)],["en",Vector2i(412,915)]]:
		for n:int in STAGES:await route(n,cfg[0],cfg[1])
	if is_instance_valid(app):app.free();await settle(3)
	ck(routes.size()==8 and frames_out.size()==18,"eight actual routes and 18 requested frame captures")
	var f:=FileAccess.open(out.path_join("terrain-report.json"),FileAccess.WRITE)
	if f==null:failed+=1
	else:f.store_string(JSON.stringify({"mode":mode,"native_framebuffer":not probe,"fixture":"canonical synthetic prefix, actual Home lesson/map/node/CTA and real Board setup; private deliberate missing resource; same authored art, fixed native visual air clock only; no organic progression claim", "checks":checks,"failures":failed,"routes":routes,"frames":frames_out},"\t"));f.close()
	print("TERRAIN_CAPTURE ",("CHECKS_ONLY" if probe else "NATIVE_FRAMEBUFFER")," checks=",checks," failures=",failed," routes=",routes.size()," captures=",frames_out.size())
	quit(0 if failed==0 else 1)
