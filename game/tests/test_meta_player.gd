extends SceneTree
## Hành động của Player: phần thưởng, chi phí, ngày, mục tiêu.

var _checks := 0
var _failures := 0
var _date := "2026-12-24"


func _init() -> void:
	_campaign()
	_spending()
	_gear_and_team()
	_days()
	_random_actions()
	if _failures == 0:
		print("PASS test_meta_player: %d kiểm tra" % _checks)
	else:
		printerr("FAIL test_meta_player: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("  sai: " + label)


func _player() -> Player:
	return Player.new(Player.default_state(), func() -> String: return _date)


## Kiểm tra hành động thất bại đúng lý do và không đổi gì.
func _refused(player: Player, reason: String, action: Callable, label: String) -> void:
	var before := player.state.duplicate(true)
	var result: Dictionary = action.call()
	_check(not result.ok and result.reason == reason, "%s: %s" % [label, result])
	_check(player.state == before, label + ": không được đổi gì")
	_check(Player.REASONS.has(reason), "có câu cho " + reason)


func _campaign() -> void:
	var p := _player()
	_check(p.state.team == ["vang"] and p.state.dogs.keys() == ["vang"], "chỉ có Vàng lúc đầu")
	_check(p.team_for_stage(1) == ["vang", "muc", "milo", "bap", "lap"], "mượn cho đủ 5")
	_check(p.squad_for_stage(1).size() == 5, "đội mượn ra trận được")
	_refused(p, "order", func() -> Dictionary: return p.claim_stage(2), "nhảy màn")
	_refused(p, "unknown", func() -> Dictionary: return p.claim_stage(0), "màn 0")
	_refused(p, "unknown", func() -> Dictionary: return p.claim_stage(GameData.stage_count() + 1), "màn kế sau danh mục")
	if GameData.stage_count() >= 21:
		_refused(p, "order", func() -> Dictionary: return p.claim_stage(21), "chưa qua màn 20")
	var got := p.claim_stage(1)
	_check(got.ok and got.reward.rice == 120 and got.reward.stone == 10 and got.reward.item == "tin-collar" \
			and got.reward.tier == 1 and got.reward.dog == "muc", "thưởng màn 1: %s" % got)
	_refused(p, "claimed", func() -> Dictionary: return p.claim_stage(1), "nhận hai lần")
	var arrivals := {2: "milo", 3: "bap", 4: "lap", 8: "bao", 20: "dau"}
	for n: int in range(2, 21):
		got = p.claim_stage(n)
		_check(got.ok and got.reward.dog == arrivals.get(n, ""), "màn %d: cún %s" % [n, got.reward.dog])
		if n == 4:
			_check(p.state.bag.has("tin-collar:1") and p.state.bag.has("field-vest:1"), "đủ 2 món Canh Sân")
			_check(p.state.team == ["vang", "muc", "milo", "bap", "lap"], "đội đủ 5: %s" % [p.state.team])
	_check(p.state.dogs.size() == 7 and p.state.team.size() == 5, "7 cún, đội 5")
	# Cơm: tổng 100 + 20n của 20 màn; đá 10 mỗi màn.
	_check(p.state.rice == 6200 and p.state.stone == 200, "tổng cơm đá %d %d" % [p.state.rice, p.state.stone])
	# Mảnh: Vàng đang được chọn, 2 trùm chương × 10 và 2 lần tặng 15.
	_check(p.state.shards == {"vang": 50}, "mảnh %s" % [p.state.shards])
	var items := 0
	for count: int in p.state.bag.values():
		items += count
	_check(items == 20, "20 món")

	var join := _player()
	for n: int in range(1, 8):
		join.claim_stage(n)
	var levels := {"vang": 9, "muc": 8, "milo": 7, "bap": 6, "lap": 3}
	for id: String in levels:
		join.state.dogs[id].level = levels[id]
	join.claim_stage(8)
	_check(join.state.dogs.bao.level == 3, "cún mới ngang con thứ năm")


func _spending() -> void:
	var p := _player()
	_refused(p, "rice", func() -> Dictionary: return p.level_up("vang"), "hết cơm")
	_refused(p, "shards", func() -> Dictionary: return p.star_up("vang"), "hết mảnh")
	_refused(p, "stone", func() -> Dictionary: return p.slot_up("collar"), "hết đá")
	_refused(p, "not_owned", func() -> Dictionary: return p.level_up("dau"), "chưa có")
	_refused(p, "not_owned", func() -> Dictionary: return p.star_up("dau"), "chưa có sao")
	_refused(p, "unknown", func() -> Dictionary: return p.slot_up("mu"), "rãnh lạ")
	_check(p.next_goal().text == "còn 40 cơm nữa là Vàng lên cấp 2", "mục tiêu: " + p.next_goal().text)
	p.state.rice = 279
	_check(p.max_affordable_level("vang") == 4, "40+80+120 = 240")
	_refused(p, "rice", func() -> Dictionary: return p.level_up("vang", 5), "thiếu cho cấp 5")
	_refused(p, "max", func() -> Dictionary: return p.level_up("vang", 1), "không hạ cấp")
	_refused(p, "max", func() -> Dictionary: return p.level_up("vang", 61), "quá trần")
	_check(p.level_up("vang", 4).ok and p.state.rice == 39 and p.state.dogs.vang.level == 4, "nâng tối đa")
	p.state.rice = 1000000
	_check(p.max_affordable_level("vang") == 60, "trần 60")
	_check(p.level_up("vang", 60).ok and p.state.rice == 1000000 - (70800 - 240), "giá tới 60")
	_refused(p, "max", func() -> Dictionary: return p.level_up("vang"), "tối đa cấp")
	_check(p.next_goal().kind == "done", "hết mục tiêu")
	p.state.shards["vang"] = 90
	for star: int in [2, 3, 4, 5]:
		_check(p.star_up("vang").ok and p.state.dogs.vang.star == star, "sao %d" % star)
	_check(not p.state.shards.has("vang"), "dùng đúng 90 mảnh")
	_refused(p, "max", func() -> Dictionary: return p.star_up("vang"), "tối đa sao")
	p.state.stone = 950
	for i: int in 19:
		_check(p.slot_up("vest").ok, "rãnh")
	_check(p.state.stone == 0 and p.state.slots.vest == 20, "950 đá")
	_refused(p, "max", func() -> Dictionary: return p.slot_up("vest"), "tối đa rãnh")


func _gear_and_team() -> void:
	var p := _player()
	for n: int in [1, 2, 3]:
		p.claim_stage(n)
	_check(p.equip("vang", "collar", "tin-collar", 1).ok and not p.state.bag.has("tin-collar:1"), "mặc")
	_refused(p, "same", func() -> Dictionary: return p.equip("vang", "collar", "tin-collar", 1), "mặc lại")
	_refused(p, "no_item", func() -> Dictionary: return p.equip("muc", "collar", "tin-collar", 1), "hết món")
	_refused(p, "no_item", func() -> Dictionary: return p.equip("vang", "collar", "red-collar", 2), "sai bậc")
	_refused(p, "unknown", func() -> Dictionary: return p.equip("vang", "vest", "red-collar", 1), "sai ô")
	_refused(p, "not_owned", func() -> Dictionary: return p.equip("dau", "collar", "red-collar", 1), "cún lạ")
	_check(p.equip("vang", "collar", "red-collar", 1).ok and p.state.bag.get("tin-collar:1") == 1, "đổi món")
	_check(p.equip("vang", "collar", "").ok and p.state.bag.get("red-collar:1") == 1, "cởi")
	_refused(p, "same", func() -> Dictionary: return p.equip("vang", "collar", ""), "cởi ô trống")
	var team: Array = p.state.team.duplicate()
	team.reverse()
	_check(p.set_team(team).ok and p.state.team == team, "đổi thứ tự")
	_refused(p, "team", func() -> Dictionary: return p.set_team(["vang"]), "thiếu")
	_refused(p, "team", func() -> Dictionary: return p.set_team(["vang", "vang", "muc", "milo"]), "trùng")
	_refused(p, "team", func() -> Dictionary: return p.set_team(["vang", "dau", "muc", "milo"]), "chưa có")
	_refused(p, "not_owned", func() -> Dictionary: return p.set_focus("dau"), "chọn cún lạ")


func _days() -> void:
	_date = "2026-12-24"
	var p := _player()
	var got := p.claim_daily()
	_check(got.ok and got.reward.rice == 360 and got.reward.stone == 70 and got.reward.shards == {"vang": 8}, "quà ngày: %s" % got)
	_refused(p, "claimed", func() -> Dictionary: return p.claim_daily(), "hai lần một ngày")
	_refused(p, "not_cleared", func() -> Dictionary: return p.replay_reward(1), "chưa qua")
	p.claim_stage(1)
	for i: int in 10:
		got = p.replay_reward(1)
		_check(got.ok and got.reward.rice == 36 and got.reward.stone == 3, "đánh lại %d: %s" % [i, got])
	_refused(p, "cap", func() -> Dictionary: return p.replay_reward(1), "lượt 11")
	_date = "2026-12-25"
	_check(p.replay_reward(1).ok and p.claim_daily().ok, "ngày mới")

	# Lùi giờ: không thưởng; hôm sau của mốc mới nhận bình thường.
	_date = "2026-12-23"
	var rice: int = p.state.rice
	_check(p.claim_daily().reason == "claimed" and p.replay_reward(1).reason == "cap", "lùi giờ")
	_check(p.state.rice == rice, "lùi giờ không thêm cơm")
	# Vặn tới lại ngày đã nhận cũng không nhận lần hai.
	_date = "2026-12-25"
	_check(p.claim_daily().reason == "claimed", "vặn lùi rồi tới")

	# Lỡ đặt tới tương lai rồi chỉnh lại: không bị khóa lâu.
	_date = "2030-01-01"
	_check(p.claim_daily().ok, "tương lai")
	_date = "2026-12-26"
	_refused_reward(p, "chỉnh lại: chưa thưởng ngay")
	_date = "2026-12-27"
	_check(p.claim_daily().ok and p.replay_reward(1).ok, "hôm sau nhận bình thường")

	_date = "hỏng"
	_refused(p, "clock", func() -> Dictionary: return p.claim_daily(), "giờ hỏng")
	_refused(p, "clock", func() -> Dictionary: return p.replay_reward(1), "giờ hỏng đánh lại")
	_date = "2026-12-24"


func _refused_reward(p: Player, label: String) -> void:
	var rice: int = p.state.rice
	_check(not p.claim_daily().ok and not p.replay_reward(1).ok and p.state.rice == rice, label)


func _random_actions() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var p := _player()
	var ids: Array = GameData.DOG_IDS
	var ok := true
	for i: int in 3000:
		var id: String = ids[random.randi_range(0, 11)]
		var slot: String = GameData.SLOTS[random.randi_range(0, 3)]
		var item: String = GameData.gear().items[random.randi_range(0, 11)].id
		var before := p.state.duplicate(true)
		var result := {}
		match random.randi_range(0, 8):
			0: result = p.level_up(id, random.randi_range(0, 8))
			1: result = p.star_up(id)
			2: result = p.slot_up(slot)
			3: result = p.equip(id, slot, item, random.randi_range(1, 2))
			4: result = p.set_team([id])
			5: result = p.claim_stage(random.randi_range(1, 22))
			6: result = p.claim_daily()
			7: result = p.replay_reward(random.randi_range(0, 20))
			8: _date = "2027-01-%02d" % random.randi_range(1, 28)
		if not result.is_empty() and not result.ok and result.reason != "clock":
			# Đổi ngày chỉ ghi sổ ngày, không đụng tài nguyên.
			var after := p.state.duplicate(true)
			for key: String in ["day", "days"]:
				after.erase(key)
				before.erase(key)
			ok = ok and after == before
		ok = ok and p.state.rice >= 0 and p.state.stone >= 0 \
				and p.state.shards.values().all(func(v: int) -> bool: return v >= 0) \
				and p.state.bag.values().all(func(v: int) -> bool: return v > 0)
	_check(ok, "3000 hành động ngẫu nhiên: không âm, thất bại không đổi")
	_check(Player.sanitize(p.state) == p.state, "trạng thái giữ nguyên qua sanitize")
	_check(Player.sanitize(JSON.parse_string(JSON.stringify(p.state))) == p.state, "qua JSON")
	_check(p.state.claimed > 4, "chuỗi ngẫu nhiên có đi qua vài màn: %d" % p.state.claimed)
	_date = "2026-12-24"
