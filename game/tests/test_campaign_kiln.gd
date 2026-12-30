extends SceneTree
## Chương 3: đi qua main.tscn, đánh thật và đọc lại bản lưu ở thư mục tạm riêng.
## Không phải số liệu chơi thử người thật.
const Early := preload("res://tools/balance/early.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
const Rearrange := preload("res://tests/tools/rearrange.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const Screen := preload("res://ui/battle_screen.gd")
const Report := preload("res://ui/battle_fx/report.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL kiln: ",label)

func turn(b: DogBattle, actor: int) -> Dictionary:
	for u: DogUnit in b.units:
		u.gauge = 1000 if u.id == actor else 0
	b.step()
	return b.events.back()

func effects(e: Dictionary, kind: String, source: String = "") -> Array:
	return e.effects.filter(func(f: Dictionary) -> bool: return f.kind == kind and str(f.get("source","")) == source)

func rules() -> void:
	var squad: Array[Dictionary] = [{"id":"a","name":"A","art":"vang","role":"do","hp":1000,"power_m":100000,"speed":1,
		"range":1,"armor_pm":1000,"skill":{"kind":"nip","every":2,"hit_pm":1000},"skill_pm":1000,"set4":"","start_gauge":0,"start_shield":15}]
	var cells: Array[int] = [15]
	var stage: Dictionary = {"id":"sample","goal":"eliminate","foes":[{"id":"boss","name":"Cua","art":"boss","cell":10,"hp":4000,
		"power":2,"speed":1,"range":1,"pattern":"near","tag":"shell","shell":true,"shell_plates":2}],"hot_cells":[15]}
	var b := DogBattle.create(stage,cells,squad,1000)
	var e := turn(b,0)
	expect(b.units[1].hp == 3965 and b.units[1].shell_plates == 2, "đòn thường chỉ 35% trước phá vỏ")
	expect(b.units[0].hp == 965 and b.units[0].shield == 0 and b.units[0].stat_damage == 35,"nhiệt 50 qua khiên 15; không tính là sát thương của cún")
	expect(effects(e,"blocked","kiln").size() == 1 and effects(e,"damage","kiln").size() == 1,"telegraph nguồn nhiệt")
	e = turn(b,0)
	expect(b.units[1].hp == 3930 and b.units[1].shell_plates == 1 and effects(e,"shell_crack").size() == 1,"chiêu 1 rạn đúng 1 lớp")
	turn(b,0)
	e = turn(b,0)
	expect(b.units[1].hp == 3795 and b.units[1].shell_plates == 0 and effects(e,"shell_crack").size() == 1,"chiêu 2 phá vỏ và đánh đủ")
	turn(b,0)
	expect(b.units[1].hp == 3695,"đòn thường sau phá vỏ đánh đủ")
	b.units[0].hp = 1
	turn(b,0)
	expect(b.outcome == "lost" and Report.first_fall(b).source == "kiln" and Report.reason_text(b,cells).contains("gạch nóng"),"gục do nhiệt không gán công cho quái")
	stage.hot_cells = [10]
	b = DogBattle.create(stage,cells,squad,1000)
	e = turn(b,1)
	expect(b.units[1].hp == 3800 and effects(e,"damage","kiln").size() == 1,"quái cũng bị 5% nhiệt khi kết lượt trên ô")
	stage.hot_cells = [11]
	b = DogBattle.create(stage,cells,squad,1000)
	turn(b,0)
	expect(b.units[0].hp == 1000 and b.units[0].shield == 15,"kết lượt ở ô bình thường không bị đốt")
	for bad: Array in [[2,2],[-1],[30],[1.5]]:
		stage.hot_cells = bad
		expect(DogBattle.check(stage,cells,squad,1000) != "", "bắt ô hỏng %s" % [bad])
	stage.hot_cells = []
	stage.foes[0].shell_plates = 0
	expect(DogBattle.check(stage,cells,squad,1000) != "", "không nhận 0 lớp")
	stage.foes[0].shell_plates = 2
	stage.foes[0].shell = false
	expect(DogBattle.check(stage,cells,squad,1000) != "", "không cho quái không vỏ dùng luật giáp")
	var old := Progression.stage_for_battle(15)
	var old_crab: Array = old.foes.filter(func(f: Dictionary) -> bool: return f.id == "cua-gom")
	expect(old_crab.size() == 1 and not old_crab[0].has("shell_plates") and old_crab[0].pattern == "near", "Cua Gốm cũ màn 15 không nhận cơ chế trùm 30")
	var boss := Progression.stage_for_battle(30)
	expect(boss.foes[0].shell_plates == 2 and boss.foes[0].pattern == "boss","màn 30 có đúng trùm hai lớp")

func _run() -> void:
	rules()
	# Bài tự động chạy nhanh hơn thời gian thực; không đo loa hoặc âm thanh.
	var saved_volume := Sfx.volume
	Sfx.volume = 0.0
	expect(GameData.validate().is_empty(), "dữ liệu campaign hợp lệ")
	expect(ResourceLoader.exists("res://assets/bg/san-lo-gom.webp"),"nền lò gốm thật đã nhập")
	var main: Control = preload("res://ui/main.tscn").instantiate()
	var dir := "user://test_kiln_" + str(Time.get_ticks_usec())
	root.size = Vector2i(390,844)
	main.save_directory = dir
	main.today = func() -> String: return "2027-01-01"
	main.playtest_enabled = false
	root.add_child(main)
	await process_frame
	# Tiền sử fixture: phần thưởng 1–20 theo thứ tự qua API Player, không sửa wallet/HP/rank.
	main.player.claim_daily()
	for n: int in range(1,21):
		Pacing.spend(main.player,{})
		expect(main.player.claim_stage(n).ok,"fixture mở màn %d" % n)
	expect(main.save_now() == OK, "lưu mốc 20")
	main.open_stage(22)
	expect(main.battle == null,"save 20 không nhảy thẳng 22")
	for n: int in range(21,31):
		Pacing.spend(main.player,{})
		main.open_stage(n)
		var b: Screen = main.battle
		expect(b != null and int(b.stage.id) == n and int(GameData.stage(n).chapter) == 3,"main mở màn %d" % n)
		if b == null:
			break
		for f in 4: await process_frame
		b.finish_loading()
		b.set_process(false)
		Rearrange.until_win(b)
		var sim := DogBattle.create(b.stage,b.formation,b.squad,b.foe_pm)
		sim.record_events = false
		var prediction := sim.run()
		expect(prediction.outcome == "won", "đội thứ tự thường đủ sức màn %d" % n)
		b.start_button.pressed.emit()
		b.skip_intro()
		b.set_speed(4)
		for step in 4000:
			if b.mode == Screen.Mode.RESULT: break
			b._process(0.125)
		expect(b.mode == Screen.Mode.RESULT and b.sim.result() == prediction, "hiển thị và mô phỏng cùng kết quả %d" % n)
		expect(b.board.mismatch() == "", "trạng thái bảng cuối khớp mô phỏng %d" % n)
		expect(main.player.state.claimed == n and main._pending.size() == 1,"thắng và chỉ ghi công một lần %d" % n)
		if main._pending.is_empty(): break
		var reward: Dictionary = main._pending[0].reward
		expect(reward.rice == 100+20*n and reward.stone == 10 and reward.item == GameData.economy().drops[n-1] and reward.tier == 2,"cơm, đá, món Tốt cố định %d" % n)
		expect(not main.player.claim_stage(n).ok, "chặn nhận lại phần thưởng đầu %d" % n)
		expect(SaveStore.new(dir).load_state().player.claimed == n, "mở lại save sau %d" % n)
		var heat := 0
		var cracks := 0
		for e: Dictionary in b.sim.events:
			heat += effects(e,"damage","kiln").size() + effects(e,"blocked","kiln").size()
			cracks += effects(e,"shell_crack").size()
		expect(heat > 0, "thực chiến có ô nóng màn %d" % n)
		expect(cracks == (2 if n == 30 else 0), "chỉ trùm 30 vỡ hai mảng %d" % n)
		if n == 30: expect(int(reward.shards.get(main.player.state.focus,0)) >= 10,"thưởng mảnh trùm chương")
		print("KILN n=",n," goal=",b.stage.goal," ticks=",b.sim.tick," heat=",heat," cracks=",cracks," drop=",reward.item," tier=",reward.tier)
		b.result_panel.list_button.pressed.emit()
		await process_frame
		expect(main.screen_name == "reward","đường game thật tới màn thưởng %d" % n)
	for i in 10:
		var replay: Dictionary = main.player.replay_reward(21)
		expect(replay.ok and replay.reward.rice == 156 and replay.reward.stone == 3 and not replay.reward.has("item"),"đánh lại không nhân đôi món")
	expect(not main.player.replay_reward(21).ok,"vẫn khóa thưởng đánh lại thứ 11")
	for node: Node in root.find_children("*","AudioStreamPlayer",true,false):
		(node as AudioStreamPlayer).stop()
		(node as AudioStreamPlayer).stream = null
	main.free()
	Sfx.volume = saved_volume
	for f in 30: await process_frame
	for filename: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(filename))
	DirAccess.remove_absolute(dir)
	print("%s test_campaign_kiln: %d/%d" % ["PASS" if failures == 0 else "FAIL",checks-failures,checks])
	quit(0 if failures == 0 else 1)
