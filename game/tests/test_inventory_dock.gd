extends SceneTree
## B1→D6→D5 shared warehouse; D2 profile contains no gear actions.
const ThemeKit := preload("res://ui/ui_theme.gd")
var app: Control
var n := 0
var fail := 0
func _initialize():
	run.call_deferred()
func ck(ok:bool, text:String):
	n+=1
	if not ok:
		fail+=1
		printerr("FAIL ",text)
func settle():
	for i in 6:
		await process_frame
func words(node:Node)->Array:
	return node.find_children("*","Label",true,false).map(func(l:Label):return l.text)
func run():
	app=load("res://ui/main.tscn").instantiate()
	app.save_directory="user://inventory_dock_"+str(OS.get_process_id())
	root.add_child(app)
	await settle()
	app.player.set_dog_name("Vàng")
	app.player.state.stone=300
	app.go("home")
	await settle()
	ck(app.screen.bag_button==null,"new save gear gate unchanged")
	app.go("bag")
	await settle()
	ck(app.screen.track_buttons.collar.disabled and app.screen.primary_button.disabled,"direct locked inventory cannot upgrade/equip")
	var locked_state:Dictionary=app.player.state.duplicate(true)
	app.screen.track_buttons.collar.pressed.emit()
	app.screen.primary_button.pressed.emit()
	ck(app.player.state==locked_state,"locked callbacks cannot spend stone")
	for stage in range(1,9):
		app.player.claim_stage(stage)
	app.player.state.stone=500
	var slots: Dictionary={"collar":1,"vest":1,"band":1,"paws":1}
	app.player.state.slots=slots.duplicate()
	app.player.state.dogs.vang.gear={"collar":{"item":"red-collar","tier":1}}
	app.player.state.bag["red-collar:1"]=3
	app.player.state.bag["rain-coat:2"]=1
	for lang:String in ["vi","en"]:
		OdLocale.language=lang
		TranslationServer.set_locale(lang)
		for res:Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915)]:
			root.size=res
			app.go("home")
			await settle()
			var inv:Button=app.screen.bag_button
			ck(inv.icon!=null and OdLocale.text("Kho đồ") in words(inv),"home visible inventory label")
			inv.pressed.emit()
			await settle()
			ck(app.screen_name=="bag" and app.screen.title_label.text==OdLocale.text("Kho đồ"),"home opens shared stock")
			var dog:Button=app.screen.dog_buttons.vang
			dog.pressed.emit()
			await settle()
			for key:String in ["collar","vest","band","paws"]:
				app.screen.tab_buttons[key].pressed.emit()
				await settle()
				ck(app.screen.track_buttons.keys()==[key] and app.screen.slot==key,"one selected-slot enhancement "+key)
				ck(not app.screen.track_buttons[key].is_visible_in_tree(), "category is context not auto upgrade")
				app.screen.find_child("UpgradeToggle",true,false).pressed.emit()
				await settle()
				ck(app.screen.track_buttons[key].is_visible_in_tree(), "explicit opens active track")
				var pic:TextureRect=app.screen.find_child("UpgradeCategoryIcon",true,false)
				ck(pic!=null and pic.texture.resource_path.ends_with("/"+key+".svg") and pic.modulate==Color.WHITE,"category-specific illustrated art stays full-color on porcelain")
				var upgrade:Button=app.screen.track_buttons[key]
				var prev:Dictionary=app.player.state.slots.duplicate()
				var stone:int=app.player.state.stone
				var price:int=Progression.slot_cost(prev[key])
				var preview:Control=app.screen.find_child("UpgradePreview",true,false)
				var want: String
				if key=="paws": want="+0.3%" if lang=="en" else "+0,3%"
				elif key=="band": want="+0.375%" if lang=="en" else "+0,375%"
				else: want="+0.75%" if lang=="en" else "+0,75%"
				ck(preview!=null and want in words(preview),"track rate exact "+key)
				upgrade.pressed.emit()
				await settle()
				ck(app.player.state.stone==stone-price and app.player.state.slots[key]==prev[key]+1,"actual upgrade cost/level "+key)
				for other:String in prev:
					if other!=key:
						ck(app.player.state.slots[other]==prev[other],"untouched non-selected slot "+other)
				ck(app.screen.slot==key,"still same category")
			app.screen.tab_buttons.collar.pressed.emit()
			await settle()
			var duplicate:Button=app.screen.item_buttons["red-collar:1"]
			duplicate.pressed.emit()
			ck(app.screen.selected_action.disabled and app.screen.grid.get_children().filter(func(n:Control):return n.get_meta("item_key","")=="red-collar:1").size()==3,"three spares are inspectable separately, cannot rewear same item")
			ck(app.screen.item_buttons.has("red-collar:1:worn"),"equipped row distinct")
			app.go("dog",{"dog":"vang"})
			await settle()
			ck(app.screen.find_child("SkillDetails",true,false)!=null and app.screen.find_child("Stat_hp",true,false)!=null,"dog skill and stat retained")
			ck(app.screen.find_child("ProfileLoadout",true,false).find_children("Slot_*","VBoxContainer",true,false).size()==4 and app.screen.find_child("ProfileLoadout",true,false).find_children("*","Button",true,false).is_empty(),"four profile slots read-only")
			ck(app.screen.find_children("*","Button",true,false).all(func(b:Button):return not b.text.begins_with(OdLocale.text("Mặc nhanh"))),"no quick equip in dog profile")
	app.free()
	await settle()
	print("%s inventory dock: %d/%d"%["PASS" if fail==0 else "FAIL",n-fail,n])
	quit(1 if fail else 0)
