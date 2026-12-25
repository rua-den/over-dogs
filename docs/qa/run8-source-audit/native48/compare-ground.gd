extends SceneTree
const DIRS := ["s","n","nw","se","ne","sw","w","e"]
const DIAG := 0.7071067811865476
const VECTORS := [Vector2.DOWN,Vector2.UP,Vector2(-DIAG,-DIAG),Vector2(DIAG,DIAG),Vector2(DIAG,-DIAG),Vector2(-DIAG,DIAG),Vector2.LEFT,Vector2.RIGHT]
var pivot := Vector2.ZERO
var ms:Array=[]
var span:int=0
const SPEED := 34.0 * 48.0 / 100.0
var shelf: Array = []
var stage: Node2D
var yard: Texture2D
var path: String
var which:int=0
var terrain:bool=false
var shown:bool=true
var moving:bool=false
var playback:bool=false
var captured_index:int=0
var elapsed:float=0.0
var steps:Array[int]=[]
func _initialize()->void:run.call_deferred()
func texture(p:String)->ImageTexture:
	var im:=Image.load_from_file(p)
	assert(im!=null and not im.is_empty())
	return ImageTexture.create_from_image(im)
func frame_region(index:int)->Rect2:return Rect2(posmod(index,12)*128,0,128,128)
func draw_all()->void:
	var font:=ThemeDB.fallback_font
	stage.draw_rect(Rect2(Vector2.ZERO,Vector2(root.size)),Color("#273c38"))
	if terrain:stage.draw_texture_rect(yard,Rect2(0,0,648,452),false)
	if moving:
		for k:int in 4:
			stage.draw_string(font,Vector2(84+140*k,18),["R1 neutral","R2 neutral","R1 yard","R2 yard"][k],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
		for r:int in 8:
			var y:=29+r*70
			stage.draw_rect(Rect2(2,y,43,48),Color("#1b2628"))
			stage.draw_string(font,Vector2(12,y+28),DIRS[r].to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
			for k:int in 4:
				var bg:=Rect2(48+150*k,y,144,65)
				stage.draw_rect(bg,Color("#273c38"))
				if k>=2:stage.draw_texture_rect_region(yard,bg,Rect2(145,290+r*29,144,65))
				var base: Vector2=bg.position+Vector2(72,53) + VECTORS[r]*(elapsed * SPEED - 5.4)
				# Registration is world-ground. All eight poses use the same playback pivot.
				if shown:stage.draw_texture_rect_region(shelf[k%2][r],Rect2((base-pivot).round(),Vector2(48,48)),frame_region(captured_index))
	else:
		for r:int in 8:
			stage.draw_rect(Rect2(2,30+r*52,43,48),Color("#1b2628e8"))
			stage.draw_string(font,Vector2(10,59+r*52),DIRS[r].to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
			for c:int in 12:
				var x:=48+c*49
				if r==0:stage.draw_string(font,Vector2(x+12,20),"F%d"%(c+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
				if shown:stage.draw_texture_rect_region(shelf[which][r],Rect2(x,30+r*52,48,48),frame_region(c))
func take(name:String)->void:
	stage.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	assert(image.get_size()==root.size)
	assert(image.save_png(path.path_join(name+".png"))==OK)
func seconds_for_pose(i:int)->float:
	var t:int=floori(float(i)/12.0)*span
	for j:int in posmod(i,12): t+=int(ms[j])
	return t/1000.0
func index_for_seconds(sec:float)->int:
	var phase:=fmod(sec*1000.0,float(span))
	for i:int in 12:
		phase-=float(ms[i]);if phase<0:return i
	return 11
func run()->void:
	var args:=OS.get_cmdline_user_args()
	assert(args.size()==4)
	var contract:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[0].path_join("manifest.json")))
	ms=contract.timings_ms.duplicate();span=int(contract.loop_ms)
	assert(ms.size()==12 and span>0 and int(ms.reduce(func(a,b):return int(a)+int(b),0))==span)
	pivot=Vector2(float(contract.pivot[0]),float(contract.pivot[1]))*(48.0/128.0)
	print("SOURCE id=",contract.id," timings=",ms," cycle=",span,"ms pivot=",contract.pivot)
	for rev:int in 2:
		var atlases:Array[Texture2D]=[]
		for code:String in DIRS:
			var t:=texture(args[rev].path_join("atlas").path_join(code+".png"))
			assert(t.get_size()==Vector2(1536,128))
			atlases.append(t)
		shelf.append(atlases)
	yard=texture(args[2])
	path=args[3]
	root.size=Vector2i(648,452)
	stage=Node2D.new();stage.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(stage);stage.draw.connect(draw_all)
	for rev:int in 2:
		which=rev;terrain=false;await take("r%d-neutral"%(rev+1))
		terrain=true;await take("r%d-yard"%(rev+1))
	shown=false
	await take("blank-yard")
	terrain=false;await take("blank-neutral")
	moving=true;shown=true
	root.size=Vector2i(648,600)
	await process_frame
	# Indexed ground playback proof: two exact cycles, identical travel for both versions.
	# Frame snapshots use the source clock, not performance of screenshot capture.
	for i:int in 25:
		captured_index=i%12;elapsed=seconds_for_pose(i)
		await take("ground-%02d"%i)
	print("PASS native fixed-index 48px: 2 revisions x 8 headings x 12 authored positions; same manifest ground pivot, 16.32 px/s, exact per-pose durations; 6 atlas/blank sheets +25 moving frames.")
	# Real wall-time playback: capture observed pose indices without writing disk while running.
	var started:=Time.get_ticks_usec()
	while elapsed < 1.5:
		elapsed=(Time.get_ticks_usec()-started)/1000000.0
		captured_index=index_for_seconds(elapsed)
		stage.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		steps.append(captured_index)
	print("Observed timed playback sequence ",steps," duration=",elapsed,"s ; no FPS or source-frame coverage inference from this timing.")
	quit()
