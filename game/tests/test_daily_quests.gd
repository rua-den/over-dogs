extends SceneTree
const D := preload("res://meta/daily_quests.gd")
const TODAY := "2026-12-25"
const LATER := "2026-12-26"
var checks := 0
var failures := 0

func ck(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL daily: ", why)


func _initialize() -> void:
	var day1 := D.open_day({}, TODAY, 1, TODAY, false)
	var day2 := D.open_day({}, TODAY, 2, TODAY, false)
	var units: Array[Dictionary] = [
		Progression.build_unit("vang", {"level":20, "star":2, "gear":{}}, {}, ["vang"])
	]
	var enc := Progression.stage_for_battle(1)
	var fight := DogBattle.create(enc, [17], units, Progression.foe_pm(1))
	ck(not D.finish_battle(day2, TODAY, TODAY, fight).finished, "unstarted is not done")
	fight.run()
	ck(fight.outcome == "won", "natural win")
	var ready := D.finish_battle(day2, TODAY, TODAY, fight)
	ck(ready.finished and not day2.finished, "immutable event")
	var weak := units.duplicate(true)
	weak[0].hp = 1
	weak[0].power_m = 1
	var lost := DogBattle.create(enc, [17], weak, Progression.foe_pm(1))
	lost.run()
	ck(lost.outcome == "lost" and D.finish_battle(day2, TODAY, TODAY, lost).finished, "a true loss counts")
	var special := enc.duplicate(true)
	special.mode = "weekly"
	var side := DogBattle.create(special, [17], units, Progression.foe_pm(1))
	side.run()
	ck(not D.finish_battle(day2, TODAY, TODAY, side).finished, "campaign-looking side ID excluded")
	ck(not D.finish_battle(day2,"2026-12-24",TODAY,fight).finished, "yesterday's battle excluded")
	ck(not D.finish_battle(day1,TODAY,TODAY,fight).finished, "quests unlock on second distinct day")
	ck(not D.claim(day2,TODAY,"quest",1).ok and not D.claim(day2,TODAY,"foo",1).ok,"no early or unknown claim")

	for stage: int in range(0,61):
		var rice := 100+20*maxi(1,stage)
		var first := D.claim(day1,TODAY,"chest",stage)
		ck(first.ok and first.rice == 3*rice and first.stone == 70 and first.shards == 8 and first.coins == 0,
			"old day 1 economy preserved")
		ck(not D.claim(first.ledger,TODAY,"chest",stage).ok and not D.claim(first.ledger,TODAY,"quest",stage).ok,
			"day 1 has no extra payout")
		for kind: String in ["chest", "quest"]:
			var a := D.claim(ready, TODAY, kind, stage)
			ck(a.ok and a.ledger.basis == maxi(1,stage), "first payout snapshots stage")
			ck(a.rice == rice*(2 if kind=="chest" else 1), "split amount")
			var decoded: Dictionary = JSON.parse_string(JSON.stringify(a.ledger))
			var after_reload := D.open_day(decoded, TODAY, 2, TODAY, false)
			ck(not D.claim(after_reload, TODAY, kind, stage).ok, "duplicate after JSON roundtrip")
			var b := D.claim(after_reload, TODAY, "quest" if kind=="chest" else "chest", 60)
			ck(b.ok and a.rice + b.rice == 3*rice and a.stone + b.stone == 70 and a.shards + b.shards == 8 and a.coins + b.coins == 1,
				"aggregate equals old budget in either order even after clearing more stages")
			ck(not D.claim(b.ledger,TODAY,"quest",stage).ok and not D.claim(b.ledger,TODAY,"chest",stage).ok, "exactly once")
	var old := D.open_day({}, TODAY, 8, TODAY, true)
	ck(not D.claim(old,TODAY,"chest",10).ok and not D.claim(old,TODAY,"quest",10).ok, "old combined chest pays no second income")
	var tomorrow := D.open_day(old,LATER,9,LATER,false)
	ck(tomorrow.basis == 0 and not tomorrow.chest and not tomorrow.quest and not tomorrow.finished, "rollover")
	ck(D.open_day(tomorrow,TODAY,9,LATER,false).is_empty(), "rollback fails closed")
	ck(D.open_day({},TODAY,9,LATER,false).is_empty(),"watermark blocks rollback even when no ledger")
	ck(not D.claim(tomorrow,TODAY,"chest",1).ok, "stale claim")
	for s: String in ["","2026-02-29","2026-00-01","2026-04-31","not-a-date","2099-1-2"]:
		ck(D.open_day({}, s, 2, "", false).is_empty(),"bad day blocked")
	ck(not D.open_day({},"2028-02-29",2,"",false).is_empty(),"real leap day")
	for x: Variant in [-1.0, 60.5, INF, "1", true]:
		var corrupt := ready.duplicate(true)
		corrupt.basis=x
		ck(not D.claim(corrupt,TODAY,"chest",1).ok and D.open_day(corrupt,LATER,3,LATER,false).is_empty(), "malformed saved basis")
	print("PASS" if failures==0 else "FAIL", " Daily quest budget: ", checks," checks, ",failures," failures (isolated; no store/UI)")
	quit(0 if failures==0 else 1)
