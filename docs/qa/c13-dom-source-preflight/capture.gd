extends SceneTree
## SOURCE-ONLY native fixture on a private checkout. No save, grant or organic gameplay.
## It instantiates patch018's UnitToken, actual bare Profile._big_view and its own
## production SpriteDb reader for legacy run-v2. Patch018 has no playable Dalmatian.
const TOKEN=preload("res://ui/unit_token.gd")
const PROFILE=preload("res://ui/screens/dog.gd")
const DB=preload("res://ui/sprite_db.gd")
const DATA="res://assets/sprites/"
const DIRS=["down","left","right","up"]
const VECTORS=[Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]
const CANVAS=Vector2i(960,610)

class MockHost extends Node:
	var _host:Control

var failures:=0
var checks:=0
var panels:Array=[]
var samples:Array=[]
var clocks:Array=[]
var alpha_rows:Array=[]
var script_refs:Dictionary={}
var out_path:String
var checks_only:=false

func _initialize()->void: run.call_deferred()

func ck(v:bool,msg:String)->bool:
	checks+=1
	if not v: failures+=1;printerr("FAIL DOM SOURCE: ",msg)
	return v

func lbl(parent:Control, at:Vector2, msg:String, pt:int=14)->void:
	var l:=Label.new();l.text=msg;l.position=at
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",Color("#f3f7f7"))
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(l)

func draw_texture_sha(i:Image)->String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(i.get_data());return h.finish().hex_encode()

func framesource(clip:String, cols:int)->void:
	var src:=Image.load_from_file(ProjectSettings.globalize_path(DATA+"dalmatian_"+clip+".png"))
	if not ck(src!=null and src.get_size()==Vector2i(128*cols,512) and src.detect_alpha()!=Image.ALPHA_NONE,"transparent source and exact cell extent "+clip):return
	for row:int in 4:
		var unique:Dictionary={}
		for col:int in cols:
			var crop:=src.get_region(Rect2i(col*128,row*128,128,128))
			var bbox:=crop.get_used_rect()
			ck(bbox.size.x>30 and bbox.size.y>50 and bbox.position.x>=0 and bbox.position.y>=0 and bbox.end.x<=128 and bbox.end.y<=128,"nonempty source "+clip+" "+str(row)+":"+str(col))
			var sum:=draw_texture_sha(crop);unique[sum]=true
			alpha_rows.append({"clip":clip,"dir":DIRS[row],"frame":col,"bounds":[bbox.position.x,bbox.position.y,bbox.size.x,bbox.size.y],"pixel_sha256":sum})
			if row==2:
				var left:=src.get_region(Rect2i(col*128,128,128,128));left.flip_x()
				ck(sum!=draw_texture_sha(left),"right not a literal horizontally mirrored left "+clip+" "+str(col))
		ck(unique.size()==cols,"all source poses distinct in "+clip+":"+str(row))

func get_tok(art:Dictionary, side:int)->Control:
	var u:=DogUnit.new();u.id=0;u.roster_id="dom";u.name="Đốm";u.art="dalmatian";u.hp=100;u.max_hp=100
	var t:Control=TOKEN.new();t.setup(u);t.art=art;t.cell_px=side;t.size=Vector2(side,side);t.show_bars=false
	ck(t.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,"production UnitToken sampling")
	return t

func same_ms(observed:Array, exact:Array)->bool:
	if observed.size()!=exact.size():return false
	for i:int in exact.size():
		if typeof(observed[i]) not in [TYPE_INT,TYPE_FLOAT] or float(observed[i])!=float(exact[i]):return false
	return true

func gate_clock(t:Control, clip:Dictionary, direction:String, times:Array)->void:
	t.direction=direction
	var elapsed:=0.0
	for idx:int in times.size():
		t._clock=elapsed
		ck(t._frame(clip)==idx,"clock frame first ms "+direction+" "+str(idx))
		t._clock=elapsed+float(times[idx])-0.5
		ck(t._frame(clip)==idx,"clock frame last ms "+direction+" "+str(idx))
		elapsed+=float(times[idx])
	t._clock=elapsed;ck(t._frame(clip)==0,"exact loop "+direction)
	clocks.append({"direction":direction,"ms":times,"cycle":elapsed})

func scene(art:Dictionary, side:int, paint:Color, tag:String)->void:
	var panel:=Control.new();root.add_child(panel);panel.size=CANVAS
	var bg:=ColorRect.new();bg.color=paint;bg.size=CANVAS;panel.add_child(bg)
	lbl(panel,Vector2(15,8),"Đốm / Dalmatian     SOURCE PREFLIGHT • patch018 UnitToken • "+str(side)+" px cell",19)
	lbl(panel,Vector2(15,36),"Original 4-way Idle + Run. Source binding in a QA scene, not a playable release.",13)
	for idx:int in 6:
		var h:String=(["Idle 0","Idle 1","Run 0","Run 1","Run 2","Run 3"])[idx]
		lbl(panel,Vector2(93+idx*112,68),h,15)
	for row:int in 4:
		var direction:String=DIRS[row]
		lbl(panel,Vector2(15,132+row*110),direction,14)
		for col:int in 6:
			var is_run:bool=col>=2
			var idx:int=col-2 if is_run else col
			var clip:Dictionary=art.run if is_run else art.idle
			var durs:Array=clip.facing_ms.get(direction,clip.ms)
			var mid:=0.0
			for i:int in idx:mid+=float(durs[i])
			mid+=float(durs[idx])/2.0
			var t:=get_tok(art,side);panel.add_child(t)
			var anchor:=Vector2(83+col*112+(100-side)*0.5,96+row*110+(100-side)*0.5)
			t.place(anchor);t.face(VECTORS[row]);t.direction=direction
			if is_run:t.move_to(anchor+VECTORS[row]*0.1,10000.0,"walk")
			t.advance(mid,1)
			t.queue_redraw()
			ck(t._frame(clip)==idx and t.direction==direction and t.art.idle.pivot==Vector2(64,119),"render source row, pivot and actual clock "+tag+direction+str(col))
			samples.append({"plate":tag,"row":direction,"clip":"Run" if is_run else "Idle","frame":idx,"logical_cell":side,"sample_ms":mid,"dir_vector":[VECTORS[row].x,VECTORS[row].y]})
	lbl(panel,Vector2(779,68),"Bare profile",15)
	var host:=MockHost.new();host._host=Control.new();host.add_child(host._host);host._host.size=Vector2(320,568) if side==44 else Vector2(412,915)
	var sc:Control=PROFILE.new();sc.app=host
	var hero:TextureRect=sc._big_view("dalmatian",{"gear":{}})
	panel.add_child(hero);hero.position=Vector2(776,105);hero.size=hero.custom_minimum_size
	ck(hero.texture!=null and hero.texture.resource_path.ends_with("/dalmatian.webp") and hero.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"actual bare Profile hero path/filter")
	ck(int(hero.size.x) in [112,140],"bare hero size")
	var thumb:TextureRect=sc.portrait("dalmatian",44)
	panel.add_child(thumb);thumb.position=Vector2(808,305);thumb.size=Vector2(44,44)
	lbl(panel,Vector2(779,280),"44 px thumbnail",14)
	ck(thumb.texture!=null and thumb.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR,"portrait thumbnail actual control")
	sc.free();host.free()
	lbl(panel,Vector2(15,559),"down / left / right / up  •  Idle 1180/150 ms (up 640/420)  •  Run 90/95/80/95 ms  •  pivot 64,119",14)
	if not checks_only:
		for i:int in 4:await process_frame
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if ck(img!=null and img.get_size()==CANVAS,"actual framebuffer dimensions"):
			var used:Dictionary={}
			for y:int in range(0,img.get_height(),5):
				for x:int in range(0,img.get_width(),5):used[img.get_pixel(x,y).to_rgba32()]=true
			ck(used.size()>80,"nonblank native framebuffer")
			var target:=out_path.path_join(tag+".png")
			if ck(img.save_png(target)==OK,"PNG saved"):
				panels.append({"id":tag,"sha256":FileAccess.get_sha256(target),"width":img.get_width(),"height":img.get_height(),"colors_sampled":used.size(),"driver":DisplayServer.get_name()})
				print("DOM_NATIVE_FRAME ",tag," ",FileAccess.get_sha256(target))
	panel.free()

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():printerr("missing output directory");quit(2);return
	out_path=args[0];checks_only="--checks-only" in args
	if not ck(out_path.is_absolute_path() and DirAccess.dir_exists_absolute(out_path),"existing private proof dir"):quit(2);return
	if not checks_only and not ck(DisplayServer.get_name().to_lower()!="headless","actual framebuffer driver"):quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size=Vector2i.ZERO
	root.size=CANVAS
	var idle_meta:Dictionary=DB.get_art("dalmatian")
	if not ck(idle_meta.has("idle") and not idle_meta.has("run"),"stock patch018 staging registers idle only, no hidden production change"):quit(2);return
	var art:Dictionary=idle_meta.duplicate();art.run=DB._run_v2("dalmatian")
	for clip:Dictionary in [art.idle,art.run]:
		ck(clip.pivot==Vector2(64,119) and clip.cell==128 and clip.rows==DIRS,"cell, pivot and four directions")
		ck(clip.texture is CompressedTexture2D,"genuine imported texture")
	print("DOM_SOURCE_CLOCK ",JSON.stringify([art.idle.ms,art.idle.facing_ms,art.run.ms]));ck(same_ms(art.idle.ms,[1180,150]) and same_ms(art.idle.facing_ms.get("up",[]),[640,420]) and same_ms(art.run.ms,[90,95,80,95]),"exact current manifest times")
	framesource("idle",2);framesource("run",4)
	var token:=get_tok(art,44)
	for dir:String in DIRS:
		gate_clock(token,art.idle,dir,art.idle.facing_ms.get(dir,art.idle.ms))
		gate_clock(token,art.run,dir,art.run.ms)
	token.free()
	for pair:Array in [[44,Color("#243d43"),"dom-44-graphite"],[100,Color("#756650"),"dom-100-earth"]]:
		await scene(art,pair[0],pair[1],pair[2])
	ck(samples.size()==48 and (checks_only or panels.size()==2),"48 displayed samples and 2 authentic captures")
	var rep={"scope":"source-only; real patch018 UnitToken/Profile methods, private QA art binding and synthetic time samples; not owned gameplay release","driver":DisplayServer.get_name(),"checks_only":checks_only,"checks":checks,"failures":failures,"frames":panels,"clock":clocks,"samples":samples,"alpha":alpha_rows}
	var f:=FileAccess.open(out_path.path_join("observations-probe.json" if checks_only else "observations.json"),FileAccess.WRITE);f.store_string(JSON.stringify(rep,"\t")+"\n");f.close()
	print("DOM_SOURCE END checks=",checks," failures=",failures," frames=",panels.size()," samples=",samples.size()," display=",DisplayServer.get_name())
	quit(0 if failures==0 else 1)
