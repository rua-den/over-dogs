extends SceneTree
## Coach suggests legal UI-only formation moves. Battle simulation is not used or modified here.
const Battle := preload("res://ui/battle_screen.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func run() -> void:
	var battle := Battle.new()
	battle.formation.assign([22,16,18,25,29])
	battle.squad.assign([{"role":"do"},{"role":"do"},{"role":"can"},{"role":"sua"},{"role":"ho"}])
	battle.stage = {}
	ck(battle._coach_target(0)==17, "tank moves forward in its column")
	battle.squad[0].role = "can"
	ck(battle._coach_target(0)==17, "bite moves forward in its column")
	battle.squad[0].role = "sua"
	ck(battle._coach_target(0)==27, "ranged moves back in its column")
	battle.squad[0].role = "ho"
	ck(battle._coach_target(0)==27, "support moves back in its column")
	battle.squad[0].role = "do"
	battle.stage.blocked_cells = [15,17,19]
	ck(battle._coach_row(battle._coach_target(0))==battle._coach_row(22), "blocked front picks legal lateral")
	battle.stage.blocked_cells = [15,17,19,20,21,23,24]
	var target := battle._coach_target(0)
	ck(target>=15 and target<30 and not battle.formation.has(target) and not target in battle.stage.blocked_cells,
		"front/lateral blocked: nearest legal fallback, not blocked")
	battle.stage.blocked_cells = [15,17,19,20,21,23,24,26,27,28]
	target = battle._coach_target(0)
	ck(target != 22 and battle.formation.has(target) and not target in battle.stage.blocked_cells,
		"no legal empty tile: legal distinct teammate swap")
	battle.stage.blocked_cells = range(15,30)
	ck(battle._coach_target(0)==-1, "unavailable board doesn't invent a target")
	ck(battle._coach_move_text(0, -1) == OdLocale.text("2/3 · Không còn ô hợp lệ. Bấm Bỏ hướng dẫn."),
		"no arrow never claims a marked tile; explicit skip")
	battle.free()
	print("%s coach role target: %d/%d" % ["PASS" if failures==0 else "FAIL", checks-failures, checks])
	quit(int(failures>0))
