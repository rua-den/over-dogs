extends SceneTree
## Independent Design UI probe. Actual root input and Godot framebuffer if renderer exists.
## Args: OUTPUT vi|en WIDTH HEIGHT before|after. Fixture: real M90.
const MAIN := preload("res://ui/main.tscn")
const FIXTURE := "res://tests/fixtures/c16-pilot/0/save.json"
const FIXTURE_SHA := "75f16bd9b440c438e7f563f1d9e48542b3198615552620512e4e78df0868b3d4"
var main: Control
var out: String
var after: bool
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
func full_rows(grid:GridContainer,scroll:ScrollContainer,columns:int)->int:
	var rr:=scroll.get_global_rect()
	var n:=0
	for j in range(0,grid.get_child_count(),columns):
		var best:=true
		for i in range(j,mini(j+columns,grid.get_child_count())):
			if not rr.grow(0.5).encloses(grid.get_child(i).get_global_rect()):best=false
		if not best:break
		n+=1
	return n
func run()->void:
	var argv:=OS.get_cmdline_user_args()
	if argv.size()!=5: printerr("args output language width height before|after");quit(2);return
	out=argv[0];after=argv[4]=="after"
	results["phase"]=argv[4];results["language"]=argv[1];results["dimensions"]=[int(argv[2]),int(argv[3])]
	root.size=Vector2i(int(argv[2]),int(argv[3]))
	var isolated:String="user://w2-design-%s"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(isolated)
	OdLocale.preference_path=isolated.path_join("locale.cfg")
	check(OdLocale.change(argv[1])==OK,"locale")
	check(FileAccess.get_sha256(FIXTURE)==FIXTURE_SHA,"fixture hash")
	check(DirAccess.copy_absolute(ProjectSettings.globalize_path(FIXTURE),isolated.path_join(SaveStore.MAIN))==OK,"copy isolated save")
	main=MAIN.instantiate();main.save_directory=isolated;main.today=func()->String:return "2026-12-27"
	main.playtest_enabled=false;main.bench_enabled=false;root.add_child(main)
	await frames(16)
	var snapshot:Dictionary=main.state.duplicate(true)
	var save_sha:=FileAccess.get_sha256(isolated.path_join(SaveStore.MAIN))
	if not check(main.screen_name=="home","true mature yard"): finish();return
	await click(main.screen.team_button,"yard/team")
	if not check(main.screen_name=="team","actual Team route"):finish();return
	var t=main.screen
	var board:GridContainer=t.find_child("FormationBoard",true,false)
	var team_scroll:ScrollContainer=t.body.get_parent()
	measure(board,"team/board")
	measure(t._grid,"team/roster",false)
	measure(t._hint,"team/hint")
	measure(t.primary_button,"team/save",true,true)
	measure(t.back_button,"team/back",true,true)
	check(board.columns==5 and board.get_child_count()==15,"actual 15 cells/5 columns")
	var board_rect:=board.get_global_rect()
	results.metrics["team/full_rows"]=full_rows(t._grid,team_scroll,3)
	if after:
		check(results.metrics["team/full_rows"]>=2,"minimum 2 complete roster rows")
		if root.size.x==320:
			check(rect(t._grid).position.y<=285.0,"compact roster y<=285")
			check(results.metrics["team/full_rows"]>=3,"three whole mature roster rows at320")
		measure(t.detail_button,"team/details",true,true)
		check(t._detail==null,"details not auto open")
	for at:int in t.board_cells: measure(t.board_cells[at],"team/cell/"+str(at),true,true)
	for id:String in t.dog_buttons:
		check((t.dog_buttons[id].get_node_or_null("OnBoard")!=null)==(id in t.picked),"membership "+id)
		measure(t.dog_buttons[id],"team/roster/"+id,false,true)
	await shot("team-entry")
	await click(t.board_cells[16],"team/select-muc")
	check(t._selected=="muc","selected exact active dog")
	var motion:=InputEventMouseMotion.new();motion.position=t.board_cells[16].get_global_rect().get_center();root.push_input(motion,true);await frames()
	await shot("team-selected")
	if after:
		check(t.board_cells[16].accessibility_name.contains(OdLocale.text("Đã chọn")),"board selected meaning")
		check(t.dog_buttons.muc.accessibility_name.contains(OdLocale.text("Đã chọn")),"roster selected meaning")
		await click(t.detail_button,"team/open-details")
		if modal("team/details"):
			check(text_of(t._detail).contains(t.player.dog_name("muc")),"correct focused detail dog")
			var skill_scroll:=main.overlay.find_child("TeamSkillScroll",true,false) as ScrollContainer
			measure(skill_scroll,"team/skill-scroll")
			await shot("team-details")
			var close_focus:=root.gui_get_focus_owner()
			await press_key(KEY_RIGHT)
			check(root.gui_get_focus_owner()==close_focus,"directional focus remains in Team modal")
			await press_key(KEY_ESCAPE)
			check(main.overlay==null and t._selected=="muc","close retains draft selection")
			check(root.gui_get_focus_owner()==t.detail_button,"restore focus Details")
			await press_key(KEY_ENTER)
			check(main.overlay!=null,"focused Enter opens details not Save")
			if main.overlay!=null:
				await press_key(KEY_ENTER)
				check(main.overlay==null,"focused Enter closes read-only modal")
	else:
		team_scroll.scroll_vertical=100000
		await frames()
		await shot("team-details")
		team_scroll.scroll_vertical=0;await frames()
	if not check(main.screen==t,"still Team"):finish();return
	await click(t.board_cells[15],"team/move-muc")
	check(t.dog_at(15)=="muc" and t.dog_at(16)=="","actual legal move")
	await shot("team-moved")
	await click(t.dog_buttons.xoay,"team/select-bench")
	check(t._selected=="xoay","selected owned bench")
	await shot("team-bench-selected")
	await click(t.board_cells[15],"team/replace-muc")
	check(t.dog_at(15)=="xoay" and "muc" not in t.picked,"actual bench replacement")
	await shot("team-replaced")
	team_scroll.scroll_vertical=100000;await frames()
	check(board.get_global_rect().is_equal_approx(board_rect),"formation pinned during scroll")
	await shot("team-scrolled")
	await click(t.back_button,"team/cancel")
	check(main.screen_name=="home" and main.state==snapshot,"cancel retains saved team")
	await click(main.screen.bag_button,"yard/bag")
	if not check(main.screen_name=="bag","actual bag route"):finish();return
	var b=main.screen
	measure(b.find_child("WornDogPreview",true,false).get_parent(),"bag/preview")
	measure(b.find_child("InventoryCount",true,false),"bag/count")
	measure(b.grid,"bag/grid",false)
	measure(b.primary_button,"bag/quick",true,true)
	measure(b.back_button,"bag/back",true,true)
	var bag_scroll:ScrollContainer=b.body.get_parent()
	measure(bag_scroll,"bag/scroll")
	check(b.grid.columns==5 and b.grid.get_child_count()==100,"100 cells 5 columns")
	check(b.owned_count==60 and b.worn_count==20,"actual owned/worn totals")
	check(not b._track_panel.visible,"only explicit upgrade show")
	var rows:=full_rows(b.grid,bag_scroll,5)
	results.metrics["bag/full_rows"]=rows
	if after:
		check(rows>=8 if root.size.x==412 else rows>=5,"bag full row no regression")
		if root.size.x==320: check(rect(b.grid).position.y<=230.0,"compact grid y<=230")
	var worn:=0
	for tile in b.grid.get_children():
		if tile.has_meta("wearer") and str(tile.get_meta("wearer"))!="":
			worn+=1
			var badge:=tile.get_node_or_null("WearerBadge") as Control
			if check(badge!=null,"badge owned "+str(worn)): check(tile.get_global_rect().grow(1).encloses(badge.get_global_rect()),"badge stays inside tile")
	check(worn==20,"worn badges all owned incl bench")
	for id:String in b.tab_buttons: measure(b.tab_buttons[id],"bag/slot/"+id,true,true)
	await shot("bag-entry")
	await click(b.tab_buttons.vest,"bag/choose-vest")
	b=main.screen
	check(b.slot=="vest" and b.owned_count==60 and b.worn_count==20,"slot only context")
	check(b._track_panel.visible != after,"expected old/new selection behavior")
	check(main.state==snapshot,"category selection no spend")
	await shot("bag-vest-selected")
	if after:
		await click(b.find_child("UpgradeToggle",true,false),"bag/explicit-upgrade")
		check(b._track_panel.visible and b.track_buttons.keys()==["vest"],"one chosen upgrade only")
	await shot("bag-upgrade-open")
	await click(b.find_child("UpgradeToggle",true,false),"bag/close-upgrade")
	check(not b._track_panel.visible,"upgrade closed")
	var own:Button=b.grid.get_child(0)
	await click(own,"bag/inspect-own")
	if modal("bag/own"):
		check(b.selected_action.accessibility_name==OdLocale.text("Cởi"),"own action remove, not auto")
		await shot("bag-worn-item")
		if after:
			var close_focus:=root.gui_get_focus_owner()
			await press_key(KEY_UP)
			check(root.gui_get_focus_owner()==b.selected_action,"directional modal focus reaches action")
			await press_key(KEY_DOWN)
			check(root.gui_get_focus_owner()==close_focus,"directional modal focus returns to Close")
		await press_key(KEY_ESCAPE)
		check(main.overlay==null,"escape closes worn")
		if after: check(root.gui_get_focus_owner()==own,"restore own item focus")
	var other:=b.item_buttons["red-collar:3:worn:muc"] as Button
	await click(other,"bag/inspect-other")
	if modal("bag/other"):
		check(b.selected_action.accessibility_name==OdLocale.text("Xem %s",b.player.dog_name("muc")),"other item inspect owner only")
		await shot("bag-other-item")
		await press_key(KEY_ESCAPE)
		if after: check(root.gui_get_focus_owner()==other,"restore other tile focus")
	var spare:=b.grid.get_child(20) as Button
	await click(spare,"bag/inspect-spare")
	if modal("bag/spare"):
		check(b.selected_action.accessibility_name==OdLocale.text("Mặc"),"spare action equip explicit")
		await shot("bag-spare-item")
		if after:
			await press_key(KEY_ENTER)
			check(main.overlay==null,"focused close enter without equip")
		else: await press_key(KEY_ESCAPE)
	check(main.state==snapshot and FileAccess.get_sha256(isolated.path_join(SaveStore.MAIN))==save_sha,"all read-only actions save bytes unchanged")
	await click(b.back_button,"bag/back-route")
	check(main.screen_name=="home","return home")
	# Authored M87 has blocked own-side cells. This is an inspection-only
	# route on the earned M90 save, not replay claimed as a win.
	main.go("team",{"stage":87});await frames()
	t=main.screen
	check(t._blocked.has(20) and t._blocked.has(24) and t._blocked.has(27),"actual authored blocked cells")
	for at:int in [20,24,27]:
		var disabled:Button=t.board_cells[at]
		check(disabled.disabled and disabled.get_node_or_null("Blocked")!=null,"blocked badge and disabled "+str(at))
	await shot("team-authored-blocked")
	check(main.state==snapshot and FileAccess.get_sha256(isolated.path_join(SaveStore.MAIN))==save_sha,"blocked route read only")
	main.free();await frames()
	# Synthetic fresh-state fixture only, separate from earned M90 save; actual
	# first-stage guest data and production Team renderer below.
	var fresh_dir:String="user://w2-design-fresh-%s"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(fresh_dir)
	OdLocale.preference_path=fresh_dir.path_join("locale.cfg");OdLocale.change(argv[1])
	main=MAIN.instantiate();main.save_directory=fresh_dir;main.today=func()->String:return "2026-12-27"
	main.playtest_enabled=false;main.bench_enabled=false;root.add_child(main);await frames()
	main.player.state=Player.default_state();main.player.set_dog_name("Vàng")
	main.go("team",{"stage":1});await frames()
	t=main.screen
	var loans:=0
	for id:String in t._guests:
		loans+=1
		var guest:Control=t.find_child("Loan_"+id,true,false)
		check(guest!=null and guest.get_node_or_null("LoanBadge")!=null,"actual guest badge "+id)
		check(not t.dog_buttons.has(id),"guest excluded from owned roster "+id)
	check(loans==4,"fresh stage1 guest fixture 4 loans")
	if after:check(t._focus_label.accessibility_name.contains(str(loans)),"explicit loan count")
	await shot("team-fresh-loans")
	finish()
func finish() -> void:
	results["renderer"]=DisplayServer.get_name()
	var fp:=FileAccess.open(out.path_join("design-receipt.json"),FileAccess.WRITE)
	fp.store_string(JSON.stringify(results,"\t")+"\n");fp.close()
	print("DESIGN ",results.checks," checks, ",results.failures.size()," failures, ",results.captures.size()," real frames")
	if main!=null: main.free()
	await frames(8)
	quit(0 if results.failures.is_empty() else 1)
