extends SceneTree
## Independent Design UI probe. Actual root input and Godot framebuffer if renderer exists.
## Args: OUTPUT vi|en WIDTH HEIGHT before|after. Fixture: real M90.
const MAIN := preload("res://ui/main.tscn")
const SKILL_ART := preload("res://ui/screens/dog_skill_art.gd")
const TEXTS := preload("res://ui/battle_fx/texts.gd")
const BAG := preload("res://ui/screens/bag.gd")
const FIXTURE := "res://tests/fixtures/c16-pilot/0/save.json"
const FIXTURE_SHA := "75f16bd9b440c438e7f563f1d9e48542b3198615552620512e4e78df0868b3d4"
var main: Control
var out: String
var after: bool
var fixture_path:String
var locale:String
var results := {"checks":0,"failures":[],"captures":[],"metrics":{}}
func _initialize() -> void: run.call_deferred()
func frames(n:int=7) -> void:
	for i in n: await process_frame
func check(ok:bool,msg:String) -> bool:
	results.checks += 1
	if not ok:
		results.failures.append(msg)
		printerr("DESIGN FAIL "+msg)
	return ok
func rect(c:Control) -> Rect2: return root.get_final_transform() * c.get_global_rect()
func measure(c:Control, label:String, onscreen:bool=true, touch:bool=false) -> bool:
	if not check(is_instance_valid(c) and c.is_visible_in_tree(),"visible "+label): return false
	var r:=rect(c)
	results.metrics[label]={"rect":[r.position.x,r.position.y,r.size.x,r.size.y],"accessibility":c.accessibility_name}
	if onscreen: check(Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(r),"inside viewport "+label)
	if touch: check(minf(r.size.x,r.size.y)>=44.0,"44px "+label)
	return true
func press_key(keycode:Key)->void:
	var key:=InputEventKey.new()
	key.keycode=keycode
	key.pressed=true
	root.push_input(key,true)
	var up:=key.duplicate() as InputEventKey
	up.pressed=false
	root.push_input(up,true)
	await frames()
func click(c:Control,label:String) -> bool:
	if not measure(c,label,true,true): return false
	if c is Button and not check(not c.disabled,"enabled "+label): return false
	var e:=InputEventMouseButton.new()
	e.position=c.get_global_rect().get_center()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	root.push_input(e,true)
	var release:=e.duplicate() as InputEventMouseButton
	release.pressed=false
	root.push_input(release,true)
	await frames()
	return true
func shot(label:String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if not check(img!=null and not img.is_empty() and img.get_size()==root.size,"real framebuffer "+label): return
	var fn:=out.path_join(label+".png")
	check(img.save_png(fn)==OK,"save "+label)
	results.captures.append({"file":fn.get_file(),"sha256":FileAccess.get_sha256(fn),"width":img.get_width(),"height":img.get_height()})
func text_of(node:Node)->String:
	var s:=""
	for l:Label in node.find_children("*","Label",true,false): s+=l.text+"\n"
	return s
func modal(label:String)->bool:
	if not check(main.overlay!=null,"actual modal "+label): return false
	var panels: Array[Node]=main.overlay.find_children("*","PanelContainer",true,false)
	if not check(not panels.is_empty(),"panel "+label): return false
	measure(panels[0],label+"/panel")
	for b:Button in main.overlay.find_children("*","Button",true,false): measure(b,label+"/"+str(b.name),true,true)
	return true
func scroll_click(c:Button,label:String)->bool:
	var x:Node=c.get_parent()
	while x!=null and not x is ScrollContainer:x=x.get_parent()
	if x is ScrollContainer:
		x.ensure_control_visible(c);await frames()
	return await click(c,label)
func start_fixture(debug:bool=false)->void:
	var isolated:String="user://w3-design-%s"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(isolated)
	OdLocale.preference_path=isolated.path_join("locale.cfg");OdLocale.change(locale)
	check(FileAccess.get_sha256(FIXTURE)==FIXTURE_SHA,"genuine M90 fixture hash")
	fixture_path=isolated.path_join(SaveStore.MAIN)
	check(DirAccess.copy_absolute(ProjectSettings.globalize_path(FIXTURE),fixture_path)==OK,"isolated fixture copy")
	main=MAIN.instantiate();main.save_directory=isolated;main.playtest_directory=isolated.path_join("playtest")
	main.today=func()->String:return "2026-12-27"
	main.playtest_enabled=debug;main.bench_enabled=debug;root.add_child(main);await frames(16)
	check(main.screen_name=="home","mature yard fixture")
func slot_rects(p:Control,key:String,expect_all:bool)->bool:
	var load:Control=p.find_child("ProfileLoadout",true,false)
	if not measure(load,key+"/loadout",expect_all,false):return false
	check(load.find_children("*","Button",true,false).is_empty(),"gear entirely read only "+key)
	var g:Dictionary=p.player.state.dogs[p.dog_id].gear
	var actual=[]
	for category:String in GameData.SLOTS:
		var slots:=load.find_children("Slot_"+category,"Control",true,false)
		if not check(slots.size()==1,"one actual slot "+category):continue
		var slot:Control=slots[0]
		measure(slot,key+"/slot/"+category,expect_all)
		var caption:=slot.find_child("SlotCaption",true,false) as Label
		if not check(caption!=null,"caption "+category):continue
		var value:String=OdLocale.text(GameData.item(g[category].item).name) if g.has(category) else OdLocale.text(BAG.SLOT_NAMES[category])
		check(caption.text==value,"exact localized item or empty category "+category)
		check(slot.accessibility_name.contains(value) if g.has(category) else slot.accessibility_name.contains(OdLocale.text("Ô này đang trống.")),"full semantics "+category)
		check(slot.get_global_rect().grow(1).encloses(caption.get_global_rect()),"caption contained "+category)
		if after:check(not p.view.get_global_rect().intersects(slot.get_global_rect()),"slot never overlaps hero "+category)
		actual.append(slot)
	for i in actual.size():
		for j in range(i+1,actual.size()):check(not actual[i].get_global_rect().intersects(actual[j].get_global_rect()),"separate slots")
	return true
func profile(p:Control,label:String,main_case:bool=false)->void:
	var sc:ScrollContainer=p.body.get_parent()
	var hero:Control=p.view
	var pinned:Control=p.find_child("ProfilePortraitRow",true,false)
	measure(pinned,label+"/pinned");measure(hero,label+"/hero")
	measure(p.title_label,label+"/title");measure(p.primary_button,label+"/level",true,true)
	measure(p.find_child("ProfileStatsCard",true,false),label+"/stats")
	var skill_card:Control=p.find_child("ProfileSkillCard",true,false)
	var skill_button:Button=p.find_child("SkillDetails",true,false)
	measure(skill_card,label+"/skill",false);measure(skill_button,label+"/skill-details",true,true)
	check(not sc.is_ancestor_of(hero),"hero pinned")
	if after:
		check(not sc.is_ancestor_of(p.find_child("ProfileLoadout",true,false)),"gear pinned around hero")
		if root.size.x==320 and main_case:
			check(rect(pinned).end.y<=146.0,"compact 320 hero")
			check(rect(skill_button).position.y<=301.0,"skill no lower than old entry")
			check(rect(skill_card).end.y<=445,"skill prose/effect fit above fold Muc")
	var data:Dictionary=GameData.dog(p.dog_id);var pup:Dictionary=p.player.state.dogs[p.dog_id]
	var unit:=Progression.build_unit(p.dog_id,pup,p.player.state.slots,p.player.state.team)
	check(skill_button.icon==SKILL_ART.BY_KIND[data.skill.kind],"exact dog skill icon")
	check(p.find_child("SkillPreview",true,false).text==DogBattle.skill_preview(unit),"current actual skill preview")
	check(p.find_child("ProfileSpeedContext",true,false)!=null,"speed explanation retained")
	for stat:String in ["hp","power","speed"]:check(p.find_child("Stat_"+stat,true,false)!=null,"stat icon "+stat)
	check(text_of(skill_card).contains(OdLocale.text(TEXTS.SKILLS[data.skill.kind][1])),"full written skill explanation")
	slot_rects(p,label,after)
	await shot(label+"-entry")
	if not main_case:return
	var before:Dictionary=main.state.duplicate(true)
	await click(skill_button,label+"/open-skill")
	if modal(label+"/modal"):
		var rail:HBoxContainer=main.overlay.find_child("SkillMilestones",true,false)
		var desc:Label=main.overlay.find_child("SkillExplanation",true,false)
		var status:Label=main.overlay.find_child("TierStatus",true,false)
		var effect:Label=main.overlay.find_child("TierEffect",true,false)
		check(rail.get_child_count()==4,"four real milestones")
		check(desc.text==OdLocale.text(TEXTS.SKILLS[data.skill.kind][1]),"full modal skill text")
		check(rail.get_node("Tier25").button_pressed,"Muc reached tier25 default")
		await shot(label+"-skill-current")
		for threshold:int in [1,10,25,40]:
			await click(rail.get_node("Tier%d"%threshold),label+"/tier"+str(threshold))
			var clone:=pup.duplicate();clone.level=threshold
			var u:=Progression.build_unit(p.dog_id,clone,p.player.state.slots,p.player.state.team)
			check(effect.text==DogBattle.skill_preview(u),"exact tier preview "+str(threshold))
			check(status.text.contains(OdLocale.text("Đã đạt" if pup.level>=threshold else "Chưa đạt")),"correct tier lock/reached "+str(threshold))
			check(main.state==before,"read-only tier no progression")
		await shot(label+"-skill-future")
		if after:
			for key:Key in [KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP,KEY_TAB,KEY_TAB]:
				await press_key(key)
				check(main.overlay!=null and main.overlay.is_ancestor_of(root.gui_get_focus_owner()),"modal focus trapped "+str(key))
			check(main.state==before,"arrows no spend")
		await press_key(KEY_ESCAPE)
		check(main.overlay==null and root.gui_get_focus_owner()==skill_button,"Esc restores skill opener")
		await press_key(KEY_ENTER)
		check(main.overlay!=null and main.state==before,"Enter opens skill not level")
		if main.overlay!=null:await press_key(KEY_ESCAPE)
	var y:float=hero.global_position.y
	var gear_y:float=p.find_child("ProfileLoadout",true,false).global_position.y
	sc.scroll_vertical=100000;await frames()
	check(is_equal_approx(hero.global_position.y,y),"portrait pinned while scrolling")
	if after:check(is_equal_approx(p.find_child("ProfileLoadout",true,false).global_position.y,gear_y),"gear stays pinned while scrolling")
	await shot(label+"-bottom")
	check(main.state==before,"profile inspect unchanged")
func find_handbook(s:Control)->Button:
	for b:Button in s.body.find_children("*","Button",true,false):
		if b.text=="Sổ tay" or b.text==OdLocale.text("Sổ tay"):return b
	return null
func modal_cancel_twice(label:String,trigger:Button)->void:
	await scroll_click(trigger,label+"/trigger")
	if modal(label+"/first"):
		await shot(label+"-confirm1")
		var buttons:Array[Node]=main.overlay.find_children("*","Button",true,false)
		if check(buttons.size()==2,"two options first confirmation"):
			await click(buttons[1],label+"/open-confirm2")
			if modal(label+"/second"):
				await shot(label+"-confirm2")
				var cancel:Array[Node]=main.overlay.find_children("*","Button",true,false)
				await click(cancel[0],label+"/safe-cancel")
				check(main.overlay==null,"second confirmation cancel")
func settings(s:Control,label:String,debug:bool)->void:
	var scroll:ScrollContainer=s.body.get_parent()
	var back=s.back_button;var ver=s.version_label
	measure(back,label+"/back",true,true);measure(ver,label+"/version")
	check(ver.text.contains(str(ProjectSettings.get_setting("application/config/version"))),"exact pinned build version")
	check(not scroll.is_ancestor_of(ver),"version pinned")
	for k:String in ["vi","en"]:measure(s.language_buttons[k],label+"/locale/"+k,true,true)
	measure(s.sound_button,label+"/sound",true,true)
	for speed:int in SaveStore.SPEEDS:measure(s.speed_buttons[speed],label+"/speed/"+str(speed),true,true)
	var handbook:=find_handbook(s)
	if after:
		measure(handbook,label+"/handbook",true,true)
		if root.size.x==320:
			check(rect(s.language_buttons.vi).position.y<=105,"language above old mascot")
			check(rect(s.sound_button).position.y<=177,"audio higher")
			check(rect(s.speed_buttons[1]).position.y<=255,"pace higher")
			check(rect(handbook).end.y<=rect(scroll).end.y,"Handbook in first viewport")
		check(s.language_buttons[locale].icon!=null and s.language_buttons[locale].accessibility_name.contains(OdLocale.text("Đã chọn")),"locale selection icon and meaning")
		check(s.speed_buttons[int(main.state.speed)].icon!=null,"pace selection check")
	check((s.log_button!=null)==debug and (s.bench_button!=null)==debug,"genuine feature gates for flags")
	check(s.find_child("DownloadLogCSV",true,false)==null,"native no fake Web CSV")
	await shot(label+"-entry")
	var state:Dictionary=main.state.duplicate(true);var sha:=FileAccess.get_sha256(fixture_path)
	if debug:
		check(s.new_player_button!=null and s.clear_log_button!=null,"actual local playtest controls")
		if after:check(handbook.global_position.y<s.log_button.global_position.y,"Handbook before diagnostics")
		await modal_cancel_twice(label+"-new-player",s.new_player_button)
		check(main.state==state and FileAccess.get_sha256(fixture_path)==sha,"cancel new player leaves same save")
	await modal_cancel_twice(label+"-erase",s.erase_button)
	check(main.state==state and FileAccess.get_sha256(fixture_path)==sha,"cancel erase leaves same save")
	scroll.scroll_vertical=100000;await frames()
	await shot(label+"-bottom")
	check(ver.is_visible_in_tree(),"version still visible after scroll")
	if not debug:
		# The existing non-destructive preferences may change only on this isolated copy.
		scroll.scroll_vertical=0;await frames()
		var sound:bool=main.player.state.sound
		await click(s.sound_button,label+"/toggle-sound")
		check(main.player.state.sound!=sound,"sound existing toggle")
		await click(s.sound_button,label+"/restore-sound")
		check(main.player.state.sound==sound,"sound restored")
		var speed:int=main.state.speed;var alternate:int=4 if speed!=4 else 1
		await click(s.speed_buttons[alternate],label+"/set-pace")
		check(main.state.speed==alternate,"pace preference set")
		await click(s.speed_buttons[speed],label+"/restore-pace")
		check(main.state.speed==speed,"pace restored")
		var other:="en" if locale=="vi" else "vi"
		await click(s.language_buttons[other],label+"/other-locale")
		check(OdLocale.language==other,"locale toggled exact")
		await click(s.language_buttons[locale],label+"/restore-locale")
		check(OdLocale.language==locale,"locale restored")
		check(main.player.state==state.player and main.state.speed==state.speed,"settings restore identical player fields")
		await scroll_click(handbook,label+"/guide")
		check(main.screen_name=="home" and main.overlay!=null,"actual existing guide route")
		if main.overlay!=null:await press_key(KEY_ESCAPE)
func run()->void:
	var argv:=OS.get_cmdline_user_args()
	if argv.size()!=5:printerr("output locale width height before|after");quit(2);return
	out=argv[0];locale=argv[1];after=argv[4]=="after";root.size=Vector2i(int(argv[2]),int(argv[3]))
	results["phase"]=argv[4];results["language"]=locale;results["dimensions"]=[int(argv[2]),int(argv[3])]
	await start_fixture()
	var before:Dictionary=main.state.duplicate(true);var original_sha:=FileAccess.get_sha256(fixture_path)
	await click(main.screen.dogs_button,"yard/dogs")
	if not check(main.screen_name=="dogs","actual roster route"):finish();return
	await click(main.screen.dog_buttons.muc,"dogs/muc")
	if not check(main.screen_name=="dog","actual dog route"):finish();return
	await profile(main.screen,"profile-muc",true)
	await click(main.screen.back_button,"profile/back")
	await scroll_click(main.screen.dog_buttons.vang,"dogs/vang")
	await profile(main.screen,"profile-vang")
	await click(main.screen.back_button,"profile/back-vang")
	await scroll_click(main.screen.dog_buttons.bao,"dogs/bao")
	await profile(main.screen,"profile-empty")
	await click(main.screen.back_button,"profile/back-bao")
	# Existing tested hint route with controlled target, not claiming a simulated loss.
	main.go("dog",{"dog":"muc","hint_target_level":28});await frames()
	var hint:Control=main.screen.find_child("LevelHintCard",true,false)
	check(hint!=null and main.screen.body.get_child(0).is_ancestor_of(hint),"hint first scroll card")
	measure(main.screen.hint_button,"profile/hint",true,true)
	await shot("profile-hint")
	check(main.state==before and FileAccess.get_sha256(fixture_path)==original_sha,"all read-only Profile routes unchanged save bytes")
	main.go("home");await frames();await click(main.screen.settings_button,"yard/settings")
	await settings(main.screen,"settings-normal",false)
	main.free();await frames()
	await start_fixture(true)
	# Explicit synthetic raw-name fixture on independent copy; no claim owner player name.
	main.player.set_dog_name("Bơ Đậu Phộng 50% 🐶")
	main.go("dog",{"dog":main.player.starter_id()});await frames()
	check(main.screen.title_label.text.contains(main.player.state.name),"raw long name intact")
	if after:slot_rects(main.screen,"profile-long-name",true)
	await shot("profile-long-name")
	main.go("settings");await frames();await settings(main.screen,"settings-debug",true)
	finish()
func finish()->void:
	results["renderer"]=DisplayServer.get_name()
	var fp:=FileAccess.open(out.path_join("design-receipt.json"),FileAccess.WRITE)
	fp.store_string(JSON.stringify(results,"\t")+"\n");fp.close()
	print("DESIGN ",results.checks," checks, ",results.failures.size()," failures, ",results.captures.size()," real frames")
	if main!=null:main.free()
	await frames(8);quit(0 if results.failures.is_empty() else 1)
