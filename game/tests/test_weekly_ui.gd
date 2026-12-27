extends SceneTree
## Real Screen framework + real buttons under the native F5 host. Until the router
## wires it in, this is a component test, not evidence the production menu opens it.
const Weekly := preload("res://ui/screens/weekly.gd")
var app: Control
var screen: Control
var calls: Array=[]
var checks:=0
var failures:=0

func _initialize() -> void: run.call_deferred()

func ck(ok: bool, why: String) -> void:
	checks+=1
	if not ok:
		failures+=1;printerr("FAIL ",why)

func settle() -> void:
	await process_frame
	await process_frame

func mount(arguments: Dictionary) -> void:
	if is_instance_valid(screen):
		screen.free()
	screen=Weekly.new()
	app._host.add_child(screen)
	screen.setup(app,arguments)
	screen.fight_requested.connect(func(w:int,ids:Array[String]) -> void: calls.append([w,ids]))
	await settle()

func run() -> void:
	app=load("res://ui/main.tscn").instantiate()
	app.save_directory="user://weekly_component_%s" % Time.get_ticks_usec()
	root.add_child(app)
	await settle()
	app.go("home")
	app.screen.hide()
	var p: Player=app.player
	p.state.dogs={"vang":Player._new_dog(9)}
	p.state.team=["vang"]
	p.state.name="Thử tuần"
	p.state.claimed=29
	await mount({"week":3})
	ck(screen.lock_notice.visible and screen.primary_button==null and screen.dog_buttons.is_empty(),"locked, no start below 30")
	p.state.claimed=30
	var before:=p.state.duplicate(true)
	for viewport_size: Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		root.size=viewport_size
		await settle()
		await mount({"week":3,"selected":["bad","vang","vang"]})
		ck(screen.dog_buttons.size()==12 and screen.selected_ids==["vang"],"12 canonical incl loaners with sanitized selection")
		ck(screen.dog_buttons.vang.text.contains("Trong đàn") and screen.dog_buttons.tuyet.text.contains("Mượn"),"ownership visible")
		ck(screen.dog_buttons.milo.is_inside_tree() and screen.dog_buttons.milo.is_visible_in_tree(),"real native button")
		for id:String in GameData.DOG_IDS:
			if id=="dom":
				ck(not screen.dog_buttons.has(id),"no loan button for unearned M82 rescue")
				continue
			var b: Button=screen.dog_buttons[id]
			ck(b.get_global_rect().end.x<=screen.get_global_rect().end.x+1 and b.size.y>=44,"no horizontal overflow, usable target "+id)
		ck(screen.primary_button.get_global_rect().end.y<=screen.get_global_rect().end.y+1,"CTA above bottom of screen")
		screen.dog_buttons.vang.pressed.emit()
		ck(screen.selected_ids.is_empty() and screen.primary_button.disabled,"empty lineup blocks start")
		for id:String in ["tuyet","xu","bong","bap","vang"]:
			screen.dog_buttons[id].pressed.emit()
		screen.dog_buttons.milo.pressed.emit()
		ck(screen.selected_ids==["tuyet","xu","bong","bap","vang"] and screen.toast_label.visible,"sixth does not evict a dog silently")
		var n:=calls.size()
		screen.primary_button.pressed.emit()
		ck(calls.size()==n+1 and calls[-1]==[3,["tuyet","xu","bong","bap","vang"]],"one click, stable order, current week")
		screen.dog_buttons.vang.pressed.emit()
		ck(calls[-1][1].size()==5,"emitted lineup detached from later changes")
		ck(before==p.state,"selection never changes ownership/equipped campaign team")
	p.state.weekly_last_paid=3
	await mount({"week":3,"result":{"week":3,"outcome":"won","receipt":{"ok":true,"first_clear":true,"treats":2}}})
	ck(screen.reward_label.text.contains("Đã nhận") and screen.result_label.text.contains("+2"),"receipt only, no regrant")
	await mount({"week":3,"result":{"week":3,"outcome":"won","receipt":{"ok":true,"first_clear":false,"treats":0}}})
	ck(screen.result_label.text.contains("Không cộng"),"practice victory")
	await mount({"week":2,"result":{"week":1,"outcome":"won","receipt":{"ok":false}}})
	ck(screen.reward_label.text.contains("sớm hơn") and screen.result_label.text.contains("tuần trước") and not screen.result_label.text.contains("+2"),"rollback and stale win not called paid")
	await mount({"week":3,"result":{"week":3,"outcome":"lost","receipt":{}}})
	ck(screen.result_label.text.contains("không mất lượt"),"loss retry text")
	# UI-only entitlement view; the separate C13 native test earns this via the actual battle and two disk slots.
	p.state.claimed=82
	p.state.dom_rescue=true
	p.state.dogs.dom={"level":1,"star":1,"gear":{}}
	await mount({"week":3,"selected":["dom"]})
	ck(screen.dog_buttons.size()==13 and screen.selected_ids==["dom"] and screen.dog_buttons.dom.text.contains("Trong đàn"),"earned Đốm shows as an owner, never a loaner")
	screen.back_button.pressed.emit()
	ck(app.screen_name=="map","back uses native map route")
	for i in 5: await process_frame
	app.free()
	await settle()
	print("%s Weekly chooser: %d checks, %d failures (buttons, loan ownership, receipts, 3 sizes; component scope)" % ["PASS" if failures==0 else "FAIL",checks,failures])
	quit(0 if failures==0 else 1)
