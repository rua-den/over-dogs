extends SceneTree
## Ruộng ngô: thực chạy 41–50 qua UI Godot, bảo toàn thưởng và mở Bông.
const Early := preload("res://tools/balance/early.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
const Rearrange := preload("res://tests/tools/rearrange.gd")
const Screen := preload("res://ui/battle_screen.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL corn: ",label)

func act(b: DogBattle, id: int) -> Dictionary:
	for u: DogUnit in b.units:
		u.gauge = 1000 if u.id == id else 0
	b.step()
	return b.events.back()

func frames() -> void:
	for i in 4: await process_frame

func _run() -> void:
	check(GameData.validate().is_empty(),"startup data schema")
	var saved_volume := Sfx.volume
	Sfx.volume = 0.0
	var main: Control = preload("res://ui/main.tscn").instantiate()
	var dir := "user://test_corn_" + str(Time.get_ticks_usec())
	main.save_directory = dir
	main.today = func() -> String: return "2027-01-01"
	main.playtest_enabled = false
	root.add_child(main)
	await frames()
	main.player.claim_daily()
	for n in range(1,40):
		Pacing.spend(main.player,{})
		check(main.player.claim_stage(n).ok,"fixture đã qua %d" % n)
	main.go("map",{"stage":41})
	await frames()
	check(main.screen.chapter == 4 and main.screen.selected == 40 and main.screen.chapter_buttons[4].disabled,"save 39 vẫn khóa ruộng")
	Pacing.spend(main.player,{})
	main.player.claim_stage(40)
	for n in range(41,51):
		Pacing.spend(main.player,{})
		main.go("map",{"stage":n})
		await frames()
		check(main.screen.chapter == 5 and main.screen.selected == n and not ("Nền tạm" in main.screen.route_status.text) and main.screen._field.texture.resource_path == "res://assets/bg/map-ruong-ngo.webp","mở đúng chương/nền thật %d" % n)
		check(main.player.state.dogs.has("bong") == (n > 47),"Bông chỉ có sau 47 %d" % n)
		main.screen.fight_button.pressed.emit()
		await frames()
		var b: Screen = main.battle
		if b == null:
			check(false,"tới trận %d" % n)
			break
		b.finish_loading()
		check(b.board.background != null and b.board.background.resource_path == "res://assets/bg/ground-ruong-ngo.webp","nền trận thật %d" % n)
		b.set_process(false)
		b.reset_formation()
		if n == 46:
			# Preserve the harder initial hold; UI default loses, then the player changes position.
			b.start_button.pressed.emit()
			b.skip_intro()
			b.set_speed(4)
			for step in 8000:
				if b.mode == Screen.Mode.RESULT: break
				b._process(0.125)
			check(b.mode == Screen.Mode.RESULT and b.sim.outcome == "lost", "default46 really loses")
			check(main.player.state.claimed == 45 and main._pending.is_empty(), "loss46 no unlock, no reward")
			b.result_panel.formation_pressed.emit()
		if n in [46,49]:
			# Actual board input alters the default layout to an alternative reachable formation.
			b.tap_cell(22); b.tap_cell(17)
			b.tap_cell(25); b.tap_cell(22)
			b.tap_cell(29); b.tap_cell(27)
			check(b.formation == [17,16,18,22,27], "reposition %d by taps" % n)
		Rearrange.until_win(b)
		var reference := DogBattle.create(b.stage,b.formation,b.squad,b.foe_pm)
		reference.run()
		check(reference.outcome == "won","đội mặc đồ và cấp kiếm hợp lệ thắng %d" % n)
		b.start_button.pressed.emit()
		b.skip_intro()
		b.set_speed([1,2,4][n%3])
		for step in 8000:
			if b.mode == Screen.Mode.RESULT: break
			b._process(0.125)
		check(b.mode == Screen.Mode.RESULT and b.sim.events == reference.events and b.sim.result() == reference.result(),"trace UI native đúng %d" % n)
		check(b.board.mismatch() == "" and b.board.tokens.size() == b.sim.units.size(), "token và trạng thái hiển thị đúng %d" % n)
		check(main.player.state.claimed == n and main._pending.size() == 1, "chỉ nhận thưởng một lần %d" % n)
		if main._pending.is_empty(): break
		var reward: Dictionary = main._pending[0].reward
		check(reward.rice == 100+20*n and reward.stone == 10 and reward.tier == 3 and reward.item == GameData.economy().drops[n-1],"thưởng Quý %d" % n)
		check(SaveStore.new(dir).load_state().player.claimed == n,"lưu sau khi thắng ở màn %d" % n)
		if n == 47: check(reward.dog == "bong" and main.player.state.dogs.has("bong") and not main.player.claim_stage(47).ok,"cứu Bông đúng một lần")
		var scare_count := 0
		var pushes := 0
		for event: Dictionary in b.sim.events:
			if event.kind == "scare":
				scare_count += 1
				pushes += event.effects.filter(func(e: Dictionary) -> bool: return e.kind == "push").size()
		check((scare_count > 0) == (n == 50),"dọa chỉ có ở trùm 50")
		check(pushes <= scare_count * 2,"giới hạn hai cún mỗi lần dọa")
		print("CORN n=",n," ticks=",b.sim.tick," concealed=",b.stage.conceal_cells," scares=",scare_count," pushes=",pushes," item=",reward.item)
		b.result_panel.list_button.pressed.emit()
		await frames()
		check(main.screen_name == "reward","tới trang nhận thưởng %d" % n)
	# Cùng đội đã qua 50, tính lại ba lần ở tốc độ xem khác nhau; thưởng chỉ là replay.
	var clip: Array = []
	for speed: int in [1,2,4] if main.player.state.claimed == 50 else []:
		main.open_stage(50)
		await frames()
		var again: Screen = main.battle
		again.finish_loading()
		again.set_process(false)
		again.start_button.pressed.emit()
		again.skip_intro()
		again.set_speed(speed)
		for step in 8000:
			if again.mode == Screen.Mode.RESULT: break
			again._process(0.125)
		var trace: Array = [again.sim.result(),again.sim.events]
		if clip.is_empty(): clip=trace.duplicate(true)
		check(trace==clip and again.mode==Screen.Mode.RESULT and again.board.mismatch()=="","cùng kết quả/trace thật ở tốc độ %d" % speed)
		check(main._pending.size() == 1 and not main._pending[0].first and main.player.state.claimed == 50 and not main._pending[0].reward.has("dog"),"đánh lại không nhận cứu hộ lần hai")
		again.result_panel.list_button.pressed.emit()
		await frames()
	for node: Node in root.find_children("*","AudioStreamPlayer",true,false):
		(node as AudioStreamPlayer).stop()
		(node as AudioStreamPlayer).stream = null
	main.free()
	Sfx.volume = saved_volume
	for f in 30: await process_frame
	for name: String in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)
	print("%s test_campaign_corn: %d/%d" % ["PASS" if failures == 0 else "FAIL",checks-failures,checks])
	quit(0 if failures == 0 else 1)
