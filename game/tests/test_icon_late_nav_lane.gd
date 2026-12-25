extends SceneTree
const MAIN := preload("res://ui/main.tscn")
const DAY := "2026-12-24"
const D := preload("res://meta/daily_quests.gd")
var app: Control
var checks := 0
var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL " + msg)

func frames() -> void:
	for i in 6:
		await process_frame

func _run() -> void:
	var profile := "user://icon_late_%d" % OS.get_process_id()
	OdLocale.preference_path = profile + ".cfg"
	app = MAIN.instantiate()
	app.save_directory = profile
	app.today = func() -> String: return DAY
	root.add_child(app)
	await frames()
	# Fixture only: no campaign progression or real save overwritten.
	app.player.state.claimed = 30
	app.player.state.tower_cleared = 1
	app.player.state.coins = 100
	app.player.state.treats = 3
	app.player.state.dogs = {"vang": Player._new_dog(9)}
	app.player.state.team = ["vang"]
	for lang: String in ["vi","en"]:
		OdLocale.change(lang)
		for vp: Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915)]:
			root.size = vp
			app.go("tower")
			await frames()
			var tiles: Dictionary = app.screen.floor_buttons
			ck(tiles[1].text == "1" and tiles[1].icon != null and not tiles[1].disabled, "number + clear check")
			ck(tiles[2].text == "2" and tiles[2].icon == null and not tiles[2].disabled, "next floor number")
			ck(tiles[3].text == "3" and tiles[3].icon != null and tiles[3].disabled, "locked number + lock")
			ck(tiles[3].size.y >= 52 and not tiles[3].accessibility_name.is_empty(), "tile touch/semantic")
			tiles[1].pressed.emit()
			ck(app.screen.selected == 1 and not app.screen._floor_status.text.is_empty(), "selection/detail")
			app.go("weekly", {"week":3})
			await frames()
			var entry: Dictionary = app.screen.dog_buttons
			ck(entry.vang.icon != null and entry.tuyet.icon != null and entry.vang.icon != entry.tuyet.icon, "distinct owned/borrowed badges")
			ck(entry.tuyet.text.contains(OdLocale.text(" · Mượn")) and not entry.tuyet.accessibility_name.is_empty(), "loan semantic")
			app.go("shop", {"from":"tower"})
			await frames()
			for b: Button in [app.screen.shard_button, app.screen.stone_button, app.screen.treat_button]:
				ck(b.icon != null and b.text.contains("→") and not b.accessibility_name.is_empty(), "price/units retained")
			var page := preload("res://ui/screens/daily.gd").new()
			app._host.add_child(page)
			page.setup(app, {"ledger":D.open_day({},DAY,2,DAY,true)})
			await frames()
			ck(page.chest_button.disabled and page.chest_button.text.is_empty() and page.chest_button.icon != null and not page.chest_button.tooltip_text.is_empty(),"completed chest state")
			ck(page.quest_button.disabled and page.quest_button.text.is_empty() and page.quest_button.icon != null,"completed quest state")
			page.free()
	app.free()
	print("%s icon late nav lane: %d/%d" % ["PASS" if fails == 0 else "FAIL", checks-fails, checks])
	quit(0 if fails == 0 else 1)
