extends SceneTree
## Kho thóc: nguồn gọi đàn, vật cản, đi map–trận–nhận thưởng, cứu Xoáy và tải lại.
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
		printerr("FAIL granary: ",label)

func act(b: DogBattle, id: int) -> Dictionary:
	for u: DogUnit in b.units:
		u.gauge = 1000 if u.id == id else 0
	b.step()
	return b.events.back()

func fixtures() -> void:
	var stage := Progression.stage_for_battle(40)
	var squad := Early.arrival(40).squad_for_stage(40)
	var cells: Array[int] = Early.DEFAULT.duplicate()
	var initial: int = squad.size()+stage.foes.size()
	for rule: Dictionary in [{"cells":[1,3,5,9],"count":2},{"cells":[6,7],"count":0},{"cells":[8,1],"count":1}]:
		var test := stage.duplicate(true)
		# 6,8 là bao; 7 là ô của vua, không được đẩy ra để nhường lính con.
		test.summon.candidate_cells = rule.cells
		var b := DogBattle.create(test,cells,squad,1640)
		var caller: int = squad.size()
		var king := b.units[caller]
		king.acts = 2
		var e := act(b,caller)
		check(e.kind == "summon" and b.units.size() == initial+rule.count,"chỉ tạo quân ở số ô còn trống %d" % rule.count)
		for i: int in range(initial,b.units.size()):
			var recruit := b.units[i]
			check(recruit.id == i and recruit.hp == Fx.mul(int(stage.summon.template.hp),1640) and recruit.gauge == 0 and recruit.acts == 0, "ID, máu nhân màn và chưa tới lượt")
			check(recruit.cell not in test.blocked_cells and recruit.cell in rule.cells,"không chồng bao")
		for j in 5: act(b,caller)
		check(b.units.size() == initial+rule.count,"không gọi lại khi hết chỗ hoặc đã gọi xong")
	# Dùng đòn thật để hạ vua trước lượt; đội còn lại không thừa kế quyền gọi.
	var quick := stage.duplicate(true)
	quick.foes = [quick.foes[0]]
	quick.foes[0].hp = 1
	quick.foes[0].cell = 10
	var sitter: Array[Dictionary] = [squad[0].duplicate(true)]
	sitter[0].range = 5
	var front: Array[int] = [15]
	var dead := DogBattle.create(quick,front,sitter,1000)
	act(dead,0)
	check(dead.outcome == "won" and dead.units.size() == 2,"hạ vua sớm ngăn gọi đàn")
	for bad: Array in [[-1],[1,1],[15],[10],[7]]:
		var invalid := stage.duplicate(true)
		invalid.blocked_cells = bad
		check(DogBattle.check(invalid,cells,squad,1000) != "", "bắt bao hỏng/trùng/trên quân/cọc %s" % [bad])
	var invalid := stage.duplicate(true)
	invalid.summon.max_count = 3
	check(DogBattle.check(invalid,cells,squad,1000) != "", "không tạo quá hai quân")
	# Chiêu đẩy mục tiêu đang ở ô 10 về 11; bao 11 giữ nó ở nguyên ô thay vì đẩy xuyên.
	var dog := squad[0].duplicate(true)
	dog.skill = {"kind":"herd","every":1}
	dog.role = "do"
	var one: Array[Dictionary] = [dog]
	var kept := {"id":"sack","goal":"eliminate","blocked_cells":[11],"foes":[
		{"id":"rat","name":"rat","art":"rat","tag":"rat","hp":10000,"power":3,"speed":20,"range":1,"pattern":"near","cell":10}]}
	var push := DogBattle.create(kept,front,one,1000)
	act(push,0)
	check(push.units[1].cell == 10,"đòn lùa không đẩy xuyên bao")
	kept.blocked_cells = []
	push = DogBattle.create(kept,front,one,1000)
	act(push,0)
	check(push.units[1].cell == 11,"đối chứng đẩy được khi bỏ bao")
	# Đòn xa xuyên qua ô bị chặn: khoảng cách vẫn Manhattan, không bắt line-of-sight.
	kept.blocked_cells = [11]
	kept.foes[0].cell = 6
	dog.skill = {}
	dog.range = 3
	var from16: Array[int] = [16]
	var ranged := DogBattle.create(kept,from16,one,1000)
	check(act(ranged,0).kind == "attack" and ranged.units[1].hp < ranged.units[1].max_hp,"bao chặn bước nhưng không chặn đòn xa")
	# Ca ép đối chiếu riêng cho chiêu đào / nhảy: phương án ưu tiên bị bao chặn thì phải tìm ô khác.
	for kind: String in ["dig","leap"]:
		var solo := squad[0].duplicate(true)
		solo.skill = {"kind":kind,"every":1}
		if kind == "leap": solo.skill.reach = 6
		var arranged: Array[Dictionary] = [solo]
		var route := {"id":"landing","goal":"eliminate","foes":[
			{"id":"bat","name":"Dơi","art":"crow","tag":"crow","hp":10000,"power":1,"speed":10,"range":2,"pattern":"near","cell":7 if kind=="dig" else 1}]}
		var before := DogBattle.create(route,from16,arranged,1000)
		var control := act(before,0)
		var preferred := before.units[0].cell
		check(control.skill == kind and preferred < 15 and preferred not in DogBattle.STAKE_CELLS,"ca đối chứng chiêu "+kind)
		route.blocked_cells = [preferred]
		var after := DogBattle.create(route,from16,arranged,1000)
		if after != null:
			var diverted := act(after,0)
			check(diverted.skill == kind and after.units[0].cell != preferred,"đổi điểm đáp "+kind)
		else: check(false,"dữ liệu kiểm tra điểm đáp bị sai")
	# Kiểm đường chạy, nhảy, đào, kéo lệch trên mọi màn ở 3 thế đội, kể cả cún không có trong đội mặc định.
	var special := Early.arrival(40)
	var builds: Array = []
	for ids: Array in [["milo","lap","vang","bap","muc"],["vang","milo","bao","bap","lap"]]:
		var team: Array[Dictionary] = []
		for id: String in ids: team.append(Progression.build_unit(id,special.state.dogs[id],special.state.slots,ids))
		builds.append(team)
	for n in range(31,41):
		var live := Progression.stage_for_battle(n)
		for team: Array[Dictionary] in builds:
			for layout: Array in [[22,16,18,25,29],[15,19,17,25,29],[17,16,18,22,27]]:
				var formation: Array[int] = []
				formation.assign(layout)
				var battle := DogBattle.create(live,formation,team,Progression.foe_pm(n))
				battle.run()
				var clean := true
				for e: Dictionary in battle.events:
					for fx: Dictionary in e.effects:
						if fx.kind in ["move","push","spawn"] and int(fx.to) in live.blocked_cells: clean = false
				check(clean, "đường đi/điểm đáp không xuyên bao %d" % n)

func frames() -> void:
	for i in 4: await process_frame

func _run() -> void:
	fixtures()
	var saved_volume := Sfx.volume
	Sfx.volume = 0.0
	var main: Control = preload("res://ui/main.tscn").instantiate()
	var dir := "user://test_granary_" + str(Time.get_ticks_usec())
	main.save_directory = dir
	main.today = func() -> String: return "2027-01-01"
	main.playtest_enabled = false
	root.add_child(main)
	await frames()
	main.player.claim_daily()
	for n in range(1,30):
		Pacing.spend(main.player,{})
		check(main.player.claim_stage(n).ok,"fixture đã qua %d" % n)
	main.go("map",{"stage":31})
	await frames()
	check(main.screen.chapter == 3 and main.screen.selected == 30 and main.screen.chapter_buttons[3].disabled,"save 29 vẫn khóa kho")
	Pacing.spend(main.player,{})
	main.player.claim_stage(30)
	for n in range(31,41):
		Pacing.spend(main.player,{})
		main.go("map",{"stage":n})
		await frames()
		check(main.screen.chapter == 4 and main.screen.selected == n and not ("Nền tạm" in main.screen.route_status.text) and main.screen._field.texture.resource_path == "res://assets/bg/map-kho-thoc.webp","mở đúng chương/nền thật %d" % n)
		check(not main.player.state.dogs.has("xoay"),"không nhận Xoáy sớm %d" % n)
		main.screen.fight_button.pressed.emit()
		await frames()
		var b: Screen = main.battle
		if b == null:
			check(false,"tới trận %d" % n)
			break
		b.finish_loading()
		check(b.board.background != null and b.board.background.resource_path == "res://assets/bg/ground-kho-thoc.webp","nền trận thật %d" % n)
		b.set_process(false)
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
		check(reward.rice == 100+20*n and reward.stone == 10 and reward.tier == 2 and reward.item == GameData.economy().drops[n-1],"thưởng Tốt %d" % n)
		check(SaveStore.new(dir).load_state().player.claimed == n,"lưu sau khi thắng ở màn %d" % n)
		if n == 40: check(reward.dog == "xoay" and main.player.state.dogs.has("xoay") and not main.player.claim_stage(40).ok,"mở cứu Xoáy đúng một lần ở cuối kho")
		var adds: int = b.sim.units.size() - b.squad.size() - b.stage.foes.size()
		check(adds == (2 if n == 40 else 0),"đủ viện binh thật ở màn 40")
		print("GRANARY n=",n," ticks=",b.sim.tick," walls=",b.stage.blocked_cells," adds=",adds," item=",reward.item)
		b.result_panel.list_button.pressed.emit()
		await frames()
		check(main.screen_name == "reward","tới trang nhận thưởng %d" % n)
	# Cùng đội đã qua 40, tính lại ba lần ở tốc độ xem khác nhau; thưởng chỉ là replay.
	var clip: Array = []
	for speed: int in [1,2,4]:
		main.open_stage(40)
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
		check(not main._pending[0].first and main.player.state.claimed == 40 and not main._pending[0].reward.has("dog"),"đánh lại không nhận Xoáy lần hai")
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
	print("%s test_campaign_granary: %d/%d" % ["PASS" if failures == 0 else "FAIL",checks-failures,checks])
	quit(0 if failures == 0 else 1)
