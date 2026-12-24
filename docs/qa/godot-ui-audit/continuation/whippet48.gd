extends SceneTree
var project_dir: String
var capture_dir: String
var stage: Node2D
var atlas: Array[Texture2D]=[]
var yard: Texture2D
var world_terrain:=false
var shown:=true
var live:=false
var frame:=0
const CODES=["se","n","sw","ne","w","s","e","nw"]
func _initialize() -> void:run.call_deferred()

func texture(path: String) -> Texture2D:
	var im:=Image.load_from_file(path)
	assert(im!=null and not im.is_empty())
	return ImageTexture.create_from_image(im)

func draw_stage() -> void:
	stage.draw_rect(Rect2(0,0,648,452),Color("#273c38"))
	if world_terrain:
		stage.draw_texture_rect(yard,Rect2(0,0,648,452),false)
	var font:=ThemeDB.fallback_font
	for row: int in 8:
		stage.draw_rect(Rect2(2,30+row*52,43,48),Color("#1b2628e8"))
		stage.draw_string(font,Vector2(16,59+row*52),char(65+row),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
		for col:int in (1 if live else 12):
			var index:int=frame if live else col
			var x:=48+col*49
			if row==0:stage.draw_string(font,Vector2(x+12,20),"F%d"%(index+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
			if shown:stage.draw_texture_rect_region(atlas[row],Rect2(x,30+row*52,48,48),Rect2(index*128,0,128,128))

func take(name:String) -> void:
	stage.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	assert(pic.get_size()==Vector2i(648,452))
	assert(pic.save_png(capture_dir.path_join(name+".png"))==OK)
	print("REAL ",name," ",pic.get_size())

func run() -> void:
	var a:=OS.get_cmdline_user_args()
	if a.size()!=3 and (a.size()!=5 or a[3]!="--pack-boards"):
		printerr("Usage: PACK PIXEL_DIR YARD [--pack-boards EXPECTED_BREED_ID]");quit(2);return
	project_dir=a[0];capture_dir=a[1];yard=texture(a[2])
	var boards_only:=a.size()==5
	var expected_id:String=a[4] if boards_only else "whippet"
	var manifest:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(project_dir.path_join("manifest.json")))
	if manifest.get("id","")!=expected_id:
		printerr("Manifest ID mismatch: expected "+expected_id);quit(2);return
	assert( int(manifest.pivot[0])==64 and int(manifest.pivot[1])==116 and int(manifest.cell[0])==128 and int(manifest.cell[1])==128)
	for s:String in CODES:
		var p:=project_dir.path_join("atlas").path_join(s+".png")
		var t:=texture(p);assert(t.get_size()==Vector2(1536,128));atlas.append(t)
	root.size=Vector2i(648,452)
	stage=Node2D.new();stage.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(stage);stage.draw.connect(draw_stage)
	await take("masked-dark-48")
	world_terrain=true;await take("masked-yard-48")
	shown=false;await take("blank-yard");world_terrain=false;await take("blank-dark")
	if boards_only:
		print("Native isolated 48px, 96 positions x 2 backgrounds, ",expected_id,", real neutral/yard pair plus two empty controls; no movement/live registration.");quit(0);return
	shown=true;live=true
	for i:int in 12:
		frame=i;await take("live%02d"%(i+1))
	print("Native isolated 48px, 8 directions x 12, neutral + actual yard texture; root=",root.size," ; no game/runtime registration; frame index capture not a movement/foot-contact test.")
	quit()
