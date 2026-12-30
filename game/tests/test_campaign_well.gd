extends SceneTree
## Giếng cổ: thực chạy 51–60 qua UI Godot, tầm tối, mở Xù, kết chiến dịch.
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
		printerr("FAIL well: ",label)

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
	var dir := "user://test_well_" + str(Time.get_ticks_usec())
	main.save_directory = dir
	main.today = func() -> String: return "2027-01-01"
	main.playtest_enabled = false
	root.add_child(main)
	await frames()
	main.player.claim_daily()
	for n in range(1,50):
		Pacing.spend(main.player,{})
		check(main.player.claim_stage(n).ok,"fixture đã qua %d" % n)
	main.go("map",{"stage":51})
	await frames()
	check(main.screen.chapter == 5 and main.screen.selected == 50 and main.screen.chapter_buttons[5].disabled,"save 49 vẫn khóa giếng")
	Pacing.spend(main.player,{})
	main.player.claim_stage(50)
	for n in range(51,61):
		Pacing.spend(main.player,{})
		main.go("map",{"stage":n})
		await frames()
		check(main.screen.chapter == 6 and main.screen.selected == n and not ("Nền tạm" in main.screen.route_status.text) and main.screen._field.texture.resource_path == "res://assets/bg/map-gieng-co.webp","mở đúng chương/nền thật %d" % n)
		check(main.player.state.dogs.has("xu") == (n > 52),"Xù chỉ có sau 52 %d" % n)
		main.screen.fight_button.pressed.emit()
		await frames()
		var b: Screen = main.battle
		if b == null:
			check(false,"tới trận %d" % n)
			break
		b.finish_loading()
		check(b.board.background != null and b.board.background.resource_path == "res://assets/bg/ground-gieng-co.webp","nền trận thật %d" % n)
		b.set_process(false)
		b.reset_formation()
		if n == 56:
			# Keep a hold with its original tuning: initial layout loses; move dogs and retry.
			b.start_button.pressed.emit()
			b.skip_intro()
			b.set_speed(4)
			for step in 8000:
				if b.mode == Screen.Mode.RESULT: break
				b._process(0.125)
			check(b.mode == Screen.Mode.RESULT and b.sim.outcome == "lost", "default56 really loses")
			check(main.player.state.claimed == 55 and main._pending.is_empty(), "loss56 no unlock/reward")
			b.result_panel.formation_pressed.emit()
		var layouts := {55:[22,15,19,26,28],56:[15,19,17,25,29],58:[15,19,17,25,29],59:[17,16,18,22,27]}
		if layouts.has(n):
			var desired: Array = layouts[n]
			for i in desired.size():
				if b.formation[i] == desired[i]: continue
				b.tap_cell(b.formation[i]); b.tap_cell(desired[i])
			check(b.formation == desired, "alternative board taps %d" % n)
		Rearrange.until_win(b)
		check(b.stage.range_penalty == 1, "darkness propagated %d" % n)
		for i in b.sim.units.size():
			var original: Dictionary = b.squad[i] if i < b.squad.size() else b.stage.foes[i-b.squad.size()]
			check(b.sim.units[i].range == maxi(1,int(original.range)-1),"effective native range %d/%d" % [n,i])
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
		if n == 52: check(reward.dog == "xu" and main.player.state.dogs.has("xu") and not main.player.claim_stage(52).ok,"cứu Xù đúng một lần")
		var windups := b.sim.events.filter(func(e: Dictionary) -> bool: return e.kind == "windup").size()
		var sweeps := b.sim.events.filter(func(e: Dictionary) -> bool: return e.kind == "sweep").size()
		check((sweeps > 0 and windups >= sweeps) == (n == 60),"boss telegraph and actual sweep only at60")
		if n == 60:
			check(b.stage.first_clear_epilogue.id == "vet-sang-sau-gieng-co" and not b.stage.first_clear_epilogue.text.is_empty(),"ending metadata propagated to battle (reward display separate lane)")
			var next: Dictionary = main.player.claim_stage(61)
			check(not next.ok and next.reason == ("unknown" if GameData.stage(61).is_empty() else "epilogue_pending"),"no stage61 reward before reading the stage60 ending")
		print("WELL n=",n," ticks=",b.sim.tick," windups=",windups," sweeps=",sweeps," item=",reward.item)
		b.result_panel.list_button.pressed.emit()
		await frames()
		check(main.screen_name == "reward","tới trang nhận thưởng %d" % n)
	# Cùng đội đã qua 60, tính lại ba lần ở tốc độ xem khác nhau; thưởng chỉ là replay.
	main.go("home")
	await frames()
	var yard_cta := "Chơi lại màn 60" if GameData.stage(61).is_empty() else "Đọc đoạn kết"
	check(main.player.state.claimed == 60 and main.screen.primary_button.text == yard_cta,"yard CTA preserves either the campaign end or the unread frontier gate")
	var clip: Array = []
	for speed: int in [1,2,4] if main.player.state.claimed == 60 else []:
		main.open_stage(60)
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
		check(main._pending.size() == 1 and not main._pending[0].first and main.player.state.claimed == 60 and not main._pending[0].reward.has("dog"),"đánh lại không nhận cứu hộ lần hai")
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
	print("%s test_campaign_well: %d/%d" % ["PASS" if failures == 0 else "FAIL",checks-failures,checks])
	quit(0 if failures == 0 else 1)
