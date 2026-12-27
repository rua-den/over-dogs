extends SceneTree
## Native QA plates rendered by production UnitToken & DogView with immutable shipped art.
## Staged pose/time and sample HP/ATB only; not a claim of an earned recruit.
const Token := preload("res://ui/unit_token.gd")
const DogView := preload("res://ui/screens/dog_view.gd")
const Db := preload("res://ui/sprite_db.gd")
const Relay := preload("res://ui/relay_display.gd")
const DIRS := ["down","left","right","up"]
const VECTORS := [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]
var ck_count := 0
var fails := 0
var captures := 0
var out := OS.get_environment("OVERDOGS_C13_EVIDENCE")

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, note: String) -> void:
	ck_count+=1
	if not ok:
		fails+=1
		printerr("FAIL DOM UI: ", note)

func label(parent: Control, pos: Vector2, msg: String, sz:=15) -> void:
	var l:=Label.new()
	l.position=pos
	l.text=msg
	l.add_theme_font_size_override("font_size",sz)
	parent.add_child(l)

func plate(side: int, bars: bool, art: Dictionary) -> void:
	var scene:=ColorRect.new()
	scene.color=Color("#273d42")
	scene.size=Vector2(960,610)
	root.add_child(scene)
	label(scene,Vector2(16,8),"Đốm · 4-way Idle + Run · %d px · %s" % [side, "carrier + HP/ATB" if bars else "selected + friendly mark"],20)
	label(scene,Vector2(16,37),"Native production textures, controls and clocks. Poses staged for inspection.",14)
	for j: int in 6:
		label(scene,Vector2(89+j*112,67), ["Idle 0","Idle 1","Run 0","Run 1","Run 2","Run 3"][j])
	for row: int in 4:
		label(scene,Vector2(16,130+row*108),DIRS[row])
		for col: int in 6:
			var u:=DogUnit.new()
			u.art="dalmatian"; u.roster_id="dom"; u.name="Đốm"; u.hp=80; u.max_hp=100; u.gauge=680
			var t:=Token.new()
			t.setup(u); t.cell_px=side; t.size=Vector2.ONE*side
			t.selected=not bars; t.show_bars=bars; t.relay_carrier=bars
			var anchor:=Vector2(80+col*112+(100-side)*.5,90+row*108+(100-side)*.5)
			scene.add_child(t); t.place(anchor)
			var clip: Dictionary=art.run if col>=2 else art.idle
			var index:=col-2 if col>=2 else col
			var dir:String=DIRS[row]
			var ms:Array=clip.facing_ms.get(dir,clip.ms)
			var clock:=0.
			for i: int in index: clock+=float(ms[i])
			clock+=float(ms[index])*.5
			t.direction=dir
			if col>=2: t.move_to(anchor+VECTORS[row]*.1,10000.,"walk")
			t.advance(clock,1); t.queue_redraw()
			ck(t.art.has("run") and t.art.idle.texture==art.idle.texture and t.direction==dir and t._frame(clip)==index,"actual token registers source row/clock")
			# Sample the complete badge disk against the actual atlas alpha, projected by
			# UnitToken at each staged neutral walk/idle pose. No resampling of source art.
			var source:Image=clip.texture.get_image()
			ck(source!=null,"texture pixels available")
			if source!=null:
				if source.is_compressed(): source.decompress()
				var bounds:=Relay.carrier_geometry(side,dir)
				var rad:float=bounds.size.x*.5
				if not bars:
					rad=clampf(side*.055,3.,5.5)
					bounds=Rect2((Vector2(side-rad-1 if dir=="left" else rad+1,rad+1)-Vector2.ONE*rad),Vector2.ONE*rad*2)
				var blocked:=0
				for y: int in range(floori(bounds.position.y),ceili(bounds.end.y)):
					for x: int in range(floori(bounds.position.x),ceili(bounds.end.x)):
						var px:=Vector2(x+.5,y+.5)
						if px.distance_to(bounds.get_center())>rad: continue
						var scale_to:float=side*1.2/clip.cell
						if dir=="down": scale_to*=float(art.down_scale)
						var pos:Vector2i=Vector2i(((px-Vector2(side*.5,side*(.8 if bars else .9)))/scale_to + clip.pivot).floor())
						if Rect2i(0,0,clip.cell,clip.cell).has_point(pos) and source.get_pixelv(pos+Vector2i(index,row)*int(clip.cell)).a>.5: blocked+=1
				ck(blocked==0,"native badge disk avoids opaque body "+str([side,bars,row,col,blocked]))
		var dog:Control=DogView.make("dalmatian",84,{},DIRS[row])
		scene.add_child(dog); dog.position=Vector2(812,96+row*108)
		dog.animate=false; dog._ms=650.; dog.queue_redraw()
		var actual:Dictionary=dog._draw_plan()
		ck(actual.region==Rect2(128 if row==3 else 0,row*128,128,128),"actual DogView 650ms Idle region")
	label(scene,Vector2(797,67),"Yard • 650ms",15)
	label(scene,Vector2(16,562),"Down / left / right / back. Back changes at 640ms; the other Idle facings change at 1,180ms.")
	if not out.is_empty() and DisplayServer.get_name()!="headless":
		for i: int in 4: await process_frame
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		ck(shot!=null and shot.get_size()==Vector2i(960,610),"exact X11 capture")
		if shot!=null:
			ck(shot.save_png(out.path_join("dom-%d-%s.png" % [side,"bars" if bars else "selected"]))==OK,"saved actual capture")
			captures+=1
	scene.free()

func run() -> void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size=Vector2i.ZERO
	root.size=Vector2i(960,610)
	var art:=Db.get_art("dalmatian")
	if not art.has("idle") or not art.has("run"): printerr("FAIL DOM UI: missing production sprite"); quit(1); return
	for side: int in [44,100]:
		for bars: bool in [false,true]: await plate(side,bars,art)
	print("DOM_UI_NATIVE checks=%d failures=%d captures=%d renderer=%s" % [ck_count,fails,captures,DisplayServer.get_name()])
	if fails==0: print("PASS test_c13_relay_ui_dom: %d checks" % ck_count)
	quit(1 if fails else 0)
