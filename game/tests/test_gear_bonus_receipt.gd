extends SceneTree
## Verify what actual Bag cards say at three phone widths. No balance changes.
var app: Control
var checked := 0
var failed := 0
func _initialize() -> void:
	_run.call_deferred()
func ck(ok: bool, message: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ",message)
func settle() -> void:
	for i in 6:
		await process_frame
func labels(c: Control) -> Array:
	return c.find_children("*","Label",true,false).map(func(n: Label): return n.text)
func card(key: String) -> VBoxContainer:
	app.screen.item_buttons[key].pressed.emit()
	return app.screen.detail_card
func receipt(box: VBoxContainer, node_name: String, expected: String, who: String) -> void:
	var part: Control = box.find_child(node_name,true,false)
	ck(part != null and expected in labels(part), who+" "+node_name+" "+expected)
func _run() -> void:
	app=load("res://ui/main.tscn").instantiate()
	app.save_directory="user://gear_receipt_"+str(OS.get_process_id())
	root.add_child(app)
	app.player.state = Player.default_state()
	app.player.set_dog_name("Vàng")
	app.player.state.sound=false
	for i in range(1,9):
		app.player.claim_stage(i)
	app.player.state.team=["milo"]
	app.player.state.slots={"collar":1,"vest":1,"band":1,"paws":1}
	app.player.state.dogs.milo={"level":5,"star":1,"gear":{}}
	app.player.state.dogs.muc={"level":5,"star":1,"gear":{"collar":{"item":"tin-collar","tier":1}}}
	app.player.state.bag["field-vest:1"]=1
	app.player.state.bag["field-vest:2"]=1
	app.player.state.bag["rain-coat:1"]=1
	for lang: String in ["vi", "en"]:
		OdLocale.language=lang
		TranslationServer.set_locale(lang)
		var item_pct := "+5,75%" if lang=="vi" else "+5.75%"
		for dims: Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915)]:
			root.size=dims
			app.player.state.dogs.muc.gear.erase("vest")
			var original: Dictionary=app.player.state.duplicate(true)
			app.go("bag",{"dog":"milo","slot":"vest"})
			await settle()
			var box := card("field-vest:1")
			receipt(box,"GearBase",item_pct,"Milo")
			receipt(box,"GearDelta","+11","Milo")
			receipt(box,"GearDelta",OdLocale.text("Khi mặc:"),"Milo")
			ck(box.find_children("GearSet_*","HFlowContainer",true,false).is_empty(),"No set gain for Milo")
			app.go("bag",{"dog":"muc","slot":"vest"})
			await settle()
			box=card("field-vest:1")
			receipt(box,"GearBase",item_pct,"Mực")
			receipt(box,"GearDelta","+35","Mực")
			receipt(box,"GearSet_canh","+10%","Mực")
			ck(app.player.state==original,"Browsing did not mutate the state")
			app.player.state.dogs.muc.gear.vest={"item":"field-vest","tier":1}
			app.go("bag",{"dog":"muc","slot":"vest"})
			await settle()
			box=card("field-vest:1:worn")
			receipt(box,"GearDelta","-35","Mực")
			receipt(box,"GearDelta",OdLocale.text("Khi cởi:"),"Mực")
			receipt(box,"GearSet_canh","-10%","Mực")
			box=card("rain-coat:1")
			receipt(box,"GearDelta","-22","Mực")
			receipt(box,"GearDelta",OdLocale.text("Khi thay:"),"Mực")
			receipt(box,"GearSet_canh","-10%","Mực")
			box=card("field-vest:2")
			ck(box.find_children("GearSet_*","HFlowContainer",true,false).is_empty(),"Same set stays active when replaced")
			await settle()
			var screen: Rect2=app.screen.get_global_rect()
			for row: HFlowContainer in app.overlay.find_children("Gear*","HFlowContainer",true,false):
				for child: Control in row.get_children():
					ck(child.get_global_rect().position.x>=screen.position.x-1 and child.get_global_rect().end.x<=screen.end.x+1,"No offscreen row")
	app.free()
	await settle()
	print("%s gear bonus receipt: %d/%d"%["PASS" if failed==0 else "FAIL",checked-failed,checked])
	quit(1 if failed else 0)
