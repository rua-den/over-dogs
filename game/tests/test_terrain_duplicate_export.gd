extends SceneTree
## Native source aliases are retained. Only Web export omits the duplicate resources.
const MAIN:=preload("res://ui/main.tscn")
const MAPS:=["ground-ngo-tre","ground-bo-muong","san-lo-gom","map-kho-thoc","map-ruong-ngo","map-gieng-co","map-dong-nuoc","map-do-thi","map-lien-vung","map-mang-tiep-suc","map-phong-tuyen-quy-dao","map-khong-gian-sau"]
const RAW:=["dbe7dc1f72be4f9d60be053ab95cafe6592e650e9d9371398918b5f036a84ea7","9a53e44172edfc74c2e90237dd0b2e7c545eee4fd152048393538a56863b6a81"]
const TEXPREFIX:="res://assets/bg/"
const CTE_X:=[["map-1.webp-af36d971cee632f61faf35ffaab35202.ctex","ground-ngo-tre.webp-bda10d48da86773c698aea4bf563db26.ctex"],["map-2.webp-2cff171c48e7125c302392c60c997df5.ctex","ground-bo-muong.webp-e301619cc2e595115d39c7772ab22f2d.ctex"]]
const CTE_SHA:=["16def7bcd5b98cc34b8e8cd506c7038e22cc2a4801724922cd44d9609fd4b0aa","2d049c730e3e07ecdfc1cc9015df66876cfe9d0d47335a7bdd848927a6a23e29"]
var app:Control
var checks:=0
var failures:=0
var map_checks:=0
var save_dir:="user://terrain-dedup-native-%d"%Time.get_ticks_usec()
func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
	return ok
func settle()->void:
	for i:int in 5:await process_frame
func raw_source()->void:
	var catalog:Dictionary=GameData.data().campaign
	ck(catalog.stages.size()==91 and catalog.chapters.size()==16 and catalog.stages[81].chapter==13 and catalog.stages[85].chapter==14 and catalog.stages[77].chapter==12 and catalog.stages[86].chapter==15 and catalog.stages[89].chapter==15 and catalog.stages[90].chapter==16,"all original chapters/stages retained with the authored C15 and singleton C16 append")
	for i:int in 2:
		var alias:=TEXPREFIX+"map-%d.webp"%(i+1)
		var canon:String=TEXPREFIX+String(MAPS[i])+".webp"
		ck(FileAccess.get_sha256(alias)==RAW[i] and FileAccess.get_sha256(canon)==RAW[i],"byte-identical immutable source pair "+str(i+1))
		ck(FileAccess.get_sha256("res://.godot/imported/"+CTE_X[i][0])==CTE_SHA[i] and FileAccess.get_sha256("res://.godot/imported/"+CTE_X[i][1])==CTE_SHA[i],"actual imported duplicate payload SHA "+str(i+1))
		var a:=load(alias) as Texture2D;var b:=load(canon) as Texture2D
		if not ck(a!=null and b!=null,"both native paths remain loadable"):continue
		var ia:=a.get_image();var ib:=b.get_image()
		ck(ia.get_size()==ib.get_size() and ia.get_format()==ib.get_format() and ia.has_mipmaps() and ib.has_mipmaps() and ia.get_data()==ib.get_data(),"all actual imported RGBA and mip chain bytes identical")
		ck(catalog.chapters[i].map_art==canon,"explicit canonical current map path")
	var presets:=ConfigFile.new()
	ck(presets.load("res://export_presets.cfg")==OK,"read actual export presets")
	for i:int in 3:
		var section:="preset.%d"%i
		var expected:="tests/*,tools/*" if i<2 else "tests/*,tools/*,assets/bg/map-1.webp,assets/bg/map-2.webp"
		ck(presets.get_value(section,"exclude_filter")==expected,"literal Web-only exclusions "+section)
func run()->void:
	raw_source()
	var state:=SaveStore.default_state();var player:=Player.new(state.player,func():return "2026-12-26")
	for n:int in range(1,78):
		ck(player.claim_stage(n).ok,"valid synthetic prior claim "+str(n))
		for e:Dictionary in player.unseen_epilogues():player.see("epilogue:"+e.id)
	for id:String in player.unseen_stories():player.see("story:"+id)
	player.state.name="Terrain alias QA";player.state.imported=true;player.state.sound=false;player.refresh_day()
	ck(SaveStore.new(save_dir).save_state(state)==OK,"isolated profile")
	app=MAIN.instantiate();app.save_directory=save_dir;app.today=func():return "2026-12-26";app.playtest_enabled=false;app.bench_enabled=false
	root.add_child(app);await settle()
	var before:=JSON.stringify(app.state).sha256_text();var disk:=FileAccess.get_sha256(save_dir.path_join("save.json"));var original:=GameData.data().duplicate(true)
	for dims:Vector2i in [Vector2i(320,568),Vector2i(412,915)]:
		root.size=dims;await settle();app.go("map");await settle()
		var map:Control=app.screen
		for chapter:int in range(1,13):
			var found:Button
			for button:Button in map.chapter_buttons:
				if int(button.get_meta("chapter_id"))==chapter:found=button;break
			if not ck(found!=null and not found.disabled,"actual unlocked chapter Button "+str(chapter)):continue
			found.pressed.emit();await settle()
			var expected:String=TEXPREFIX+String(MAPS[chapter-1])+".webp"
			ck(map.chapter==chapter and map._field.texture.resource_path==expected,"actual selected chapter bound to expected texture "+str(chapter))
			ck(map._field.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS and map._field.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED,"same native sampling and cover")
			ck(map._field.get_global_rect().grow(1).encloses(map._map_window.get_global_rect()) and is_equal_approx(map._field.size.x,map._map_window.size.x) and is_equal_approx(map._field.size.y,map._map_window.size.y*1.48),"actual field covers same window")
			ck(root.get_visible_rect().grow(1).encloses(map.fight_button.get_global_rect()),"complete visible CTA")
			map_checks+=4
			if chapter>2:continue
			# Only this private fixture metadata is replaced; never mutate GameData.
			var original_meta:Dictionary=map._chapters[chapter]
			var fixture:Dictionary=original_meta.duplicate(true)
			fixture.erase("map_art");map._chapters[chapter]=fixture
			map._show_chapter();await settle()
			ck(map._field.texture.resource_path==expected and not map.route_status.text.contains(OdLocale.text(" · Nền tạm")),"missing C1/C2 key still chooses exact canonical default")
			fixture["map_art"]="res://assets/bg/__qa_nonexistent_terrain__.webp"
			map._show_chapter();await settle()
			ck(map._field.texture.resource_path==TEXPREFIX+"ground-bo-muong.webp" and map.route_status.is_visible_in_tree() and map.route_status.text.contains(OdLocale.text(" · Nền tạm")),"genuine missing resource uses canonical same-pixel temporary fallback and visible label")
			map._chapters[chapter]=original_meta;map._show_chapter();await settle()
			ck(map._field.texture.resource_path==expected,"restored exact canonical map")
	ck(map_checks==96,"all 12x2 actual native chapter geometry/bindings")
	ck(GameData.data()==original and JSON.stringify(app.state).sha256_text()==before and FileAccess.get_sha256(save_dir.path_join("save.json"))==disk,"view and fallback fixture never mutate data/progress/save")
	app.free()
	print("%s terrain alias dedup: %d/%d checks, %d actual Map binding/geometry checks"%["PASS" if failures==0 else "FAIL",checks-failures,checks,map_checks])
	quit(0 if failures==0 else 1)
