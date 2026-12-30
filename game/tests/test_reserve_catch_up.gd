extends SceneTree
## Cún ngoài đội không tụt quá con thứ năm; năm con mạnh nhất không được cộng gì.
var checks := 0
var failures := 0


func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _init() -> void:
	var p := Player.new(Player.default_state(), func() -> String: return "2026-12-30")
	for n: int in range(1, 9):
		ck(p.claim_stage(n).ok, "claim " + str(n))
	ck(p.state.dogs.has("bao") and not p.state.team.has("bao"), "bao starts in reserve")
	var reserve_level: int = p.state.dogs.bao.level
	p.state.rice = 1000000
	for id: String in p.state.team:
		ck(p.level_up(id, 20).ok, "level " + id)
	ck(reserve_level < 20 and p.state.dogs.bao.level == 20, "reserve follows the fifth dog")
	ck(p.level_up("vang", 25).ok and p.state.dogs.bao.level == 20, "one dog ahead gives the reserve nothing")
	# Bản lưu cũ có cún dự bị tụt lại được kéo lên khi đổi đội.
	p.state.dogs.bao.level = 3
	var rice: int = p.state.rice
	var team: Array = p.state.team.duplicate()
	team[team.size() - 1] = "bao"
	ck(p.set_team(team).ok and p.state.dogs.bao.level == 20, "swapping in catches up")
	ck(p.state.rice == rice, "catch up costs nothing")
	# Biên nhận của Tháp và Trùm tuần đi theo hệ số mới.
	ck(int(Challenges.tower_stage(91, 30, 1).foe_pm) == 2290 and int(Challenges.tower_stage(91, 30, 30).foe_pm) == 4900, "tower slope")
	ck(int(Challenges.weekly_stage(91, 0).foe_pm) == 3650 and int(Challenges.weekly_stage(91, 1).foe_pm) == 3250, "weekly per boss")
	if failures == 0:
		print("PASS test_reserve_catch_up: %d checks" % checks)
	quit(1 if failures else 0)
