extends SceneTree
const Page := preload("res://ui/screens/daily.gd")
const D := preload("res://meta/daily_quests.gd")
var app: Control
var page: Control
var calls: Array[String] = []
var checks := 0
var failures := 0
const DAY := "2026-12-25"

func ck(valid: bool, reason: String) -> void:
	checks+=1
	if not valid:
		failures+=1
		printerr("FAIL: ",reason)


func _initialize() -> void: run.call_deferred()


func mount(ledger: Dictionary) -> void:
	if is_instance_valid(page): page.free()
	page = Page.new()
	app._host.add_child(page)
	page.setup(app, {"ledger":ledger})
	page.claim_requested.connect(func(kind: String) -> void: calls.append(kind))
	page.fight_requested.connect(func() -> void: calls.append("map"))
	await process_frame
	await process_frame


func run() -> void:
	app=load("res://ui/main.tscn").instantiate()
	app.save_directory="user://daily_comp_%d" % Time.get_ticks_usec()
	root.add_child(app)
	await process_frame
	app.go("home")
	app.screen.hide()
	var fresh:=D.open_day({},DAY,2,DAY,false)
	for vp: Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		root.size=vp
		await mount(fresh)
		ck(page.chest_button.text == "Mở rương" and page.quest_button.text == "Tới bản đồ","available actions")
		ck(page.quest_hint.text.contains("Thắng hoặc thua"),"loss counts")
		for b: Button in [page.chest_button,page.quest_button]:
			ck(b.get_global_rect().end.x <= page.get_global_rect().end.x+1 and b.size.y>=44,"native control within width/target")
		page.quest_button.pressed.emit()
		page.chest_button.pressed.emit()
		ck(calls.slice(-2) == ["map","chest"], "requests only")
		var ready:=fresh.duplicate(true)
		ready.finished=true
		await mount(ready)
		page.quest_button.pressed.emit()
		ck(calls[-1]=="quest","receive after one fight")
		await mount(D.open_day({},DAY,2,DAY,true))
		ck(page.chest_button.disabled and page.quest_button.disabled,"no duplicate CTAs for old save")
		await mount(D.open_day({},DAY,1,DAY,false))
		ck(page.quest_button==null,"no day one quest")
	# At and beyond60, actual chest/quest preview exactly matches the frozen
	# economy basis for the same locale and current authored stages.
	var original_language := OdLocale.language
	for cleared: int in [60, 63, GameData.stage_count()]:
		if cleared > GameData.stage_count():
			continue
		app.player.state.claimed = cleared
		for code: String in ["vi", "en"]:
			ck(OdLocale.change(code) == OK, "locale for reward cap")
			var ready := fresh.duplicate(true)
			ready.finished = true
			await mount(ready)
			var labels: Array[String] = []
			for item: Node in page.find_children("*", "Label", true, false):
				labels.append((item as Label).text)
			var focus_name: String = app.player.dog_name(app.player.state.focus)
			var chest := D.claim(ready, DAY, "chest", cleared)
			var quest := D.claim(ready, DAY, "quest", cleared)
			ck(chest.ok and quest.ok and chest.ledger.basis == 60 and quest.ledger.basis == 60,
				"actual capped basis %d %s" % [cleared, code])
			ck(OdLocale.text("%s cơm · %s đá · %d mảnh %s", [Player.group(chest.rice), Player.group(chest.stone),
					chest.shards, focus_name]) in labels and
				OdLocale.text("%s cơm · %s đá · %d xu", [Player.group(quest.rice), quest.stone, quest.coins]) in labels,
				"visible exact chest/quest payout at %d %s" % [cleared, code])
	OdLocale.change(original_language)
	app.free()
	print("PASS" if failures==0 else "FAIL"," Daily UI component: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
