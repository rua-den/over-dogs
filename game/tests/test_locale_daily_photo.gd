extends SceneTree
## Daily component shows actual ledger, native signals and preserved VI/EN.
## Photo UI/shaped caption, not rendered pixels or photo export.
const DailyPage := preload("res://ui/screens/daily.gd")
const Ledger := preload("res://meta/daily_quests.gd")
const Bench := preload("res://ui/bench_screen.gd")
var checks := 0
var fails := 0
var requests: Array[String] = []

func _initialize() -> void: call_deferred("_run")

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL locale auxiliary: ",why)

func frames() -> void:
	for i in 5: await process_frame

func _run() -> void:
	var old_path := OdLocale.preference_path
	var cfg := "user://locale-daily-%d.cfg" % Time.get_ticks_usec()
	OdLocale.preference_path = cfg
	OdLocale.load_preference()
	var dir := "user://locale-daily-save-%d" % Time.get_ticks_usec()
	var main: Control = preload("res://ui/main.tscn").instantiate()
	main.save_directory = dir
	main.playtest_enabled = false
	root.size = Vector2i(320,568)
	root.add_child(main)
	await frames()
	main.player.set_dog_name("Vàng 100%")
	OdLocale.change("en")
	main.go("home")
	await frames()
	main.screen.hide()
	var before: Dictionary = main.player.state.duplicate(true)
	for variant: String in ["fresh", "ready", "paid", "day1"]:
		var ledger := Ledger.open_day({},"2026-12-25",1 if variant=="day1" else 2,"2026-12-25",variant=="paid")
		if variant=="ready": ledger.finished=true
		var page := DailyPage.new()
		main._host.add_child(page)
		page.setup(main,{"ledger":ledger})
		page.claim_requested.connect(func(kind: String) -> void: requests.append(kind))
		page.fight_requested.connect(func() -> void: requests.append("map"))
		await frames()
		check(page.title_label.get_total_character_count() == "Today's rewards".length(),"title shaped in English")
		var labels: Array[String] = []
		var visible_headings: Array[String] = []
		for label: Label in page.find_children("*","Label",true,false):
			labels.append(label.text)
			var localized := String(label.tr(label.text))
			if label.get_total_character_count() == localized.length():
				visible_headings.append(localized)
		check("Today's rewards" in visible_headings and "Away chest" in visible_headings
			and (("Take the pack to battle" in visible_headings) == (variant != "day1")), "English daily headings truly shaped")
		check(labels.any(func(t: String)->bool: return t.contains("rice ·") and t.contains("shards for Vàng 100%")),"dynamic chest + exact user name")
		if variant=="paid":
			check(page.chest_button.text.is_empty() and page.chest_button.icon != null and page.chest_button.disabled
				and page.chest_button.accessibility_name == "Chest opened" and page.chest_button.tooltip_text == "Chest opened", "paid chest check icon and English meaning")
		else:
			check(page.chest_button.text == "Open chest" and not page.chest_button.disabled, "active chest CTA English")
		if variant=="day1":
			check(page.quest_button==null,"day one still no quest")
		else:
			var expected := {"fresh":"Go to map","ready":"Claim quest reward","paid":"Quest reward claimed"}
			if variant=="paid":
				check(page.quest_button.text.is_empty() and page.quest_button.icon != null and page.quest_button.accessibility_name == expected[variant]
					and page.quest_button.tooltip_text == expected[variant], "paid quest check icon and English meaning")
			else:
				check(page.quest_button.text == expected[variant], "active quest CTA English " + variant)
			check(page.quest_button.disabled == (variant=="paid"),"same claim state")
			check(page.quest_hint.text == {"fresh":"Finish one normal campaign battle. Wins or losses both count.","ready":"One battle completed. Collect the pack's reward!","paid":"Today's reward claimed."}[variant],"quest hint "+variant)
			var view: Rect2 = page.get_viewport_rect()
			check(view.encloses(page.quest_button.get_global_rect()) and page.quest_button.size.y>=44 and view.encloses(page.chest_button.get_global_rect()),"touch target at physical320")
			if variant!="paid":
				page.quest_button.pressed.emit()
				check(requests.back()==("quest" if variant=="ready" else "map"),"native request signal unchanged")
		page.free()
	check(main.player.state==before,"component and locale never mutate campaign state")
	main.go("photo")
	await frames()
	var photo: Control = main.screen
	var caption: Label = photo._stage.get_children().back()
	check(caption.text=="Vàng 100%'s pack","English caption/name preserved")
	photo.pose_button.pressed.emit()
	await frames()
	caption=photo._stage.get_children().back()
	check(caption.text=="Vàng 100%'s pack" and photo.pose==1,"pose remains functional")
	OdLocale.change("vi")
	var vi_daily := DailyPage.new()
	main._host.add_child(vi_daily)
	vi_daily.setup(main, {"ledger": Ledger.open_day({}, "2026-12-25", 2, "2026-12-25", false)})
	await frames()
	var vi_headings: Array[String] = []
	for node: Label in vi_daily.find_children("*", "Label", true, false):
		if node.get_total_character_count() == node.text.length() and node.tr(node.text) == node.text:
			vi_headings.append(node.text)
	check("Quà hôm nay" in vi_headings and "Rương vắng nhà" in vi_headings and "Dẫn đàn ra trận" in vi_headings, "VI daily headings unchanged")
	vi_daily.free()
	main.go("photo")
	await frames()
	caption=main.screen._stage.get_children().back()
	check(caption.text=="Đàn Vàng 100%","VI photo unchanged")
	OdLocale.change("en")
	var bench := Bench.new()
	root.add_child(bench)
	await frames()
	check(bench.duration_buttons.values()[0].text.begins_with("Test for "),"benchmark menu English")
	check(OdLocale.text("Đang đo · còn %d:%02d",[2,3])=="Benchmark · 2:03 left","benchmark timer format")
	bench.free()
	main.free()
	if DirAccess.dir_exists_absolute(dir):
		for n: String in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(n))
		DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute(cfg)
	OdLocale.preference_path=old_path
	OdLocale.load_preference()
	print("%s locale Daily/photo/bench %d/%d" % ["PASS" if fails==0 else "FAIL",checks-fails,checks])
	quit(0 if fails==0 else 1)
