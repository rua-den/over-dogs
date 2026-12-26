extends SceneTree
## Exercise real sequential campaign reward and acknowledgement APIs, not a second
## milestone table in runtime. Inspecting a memory must have no write side effects.
const Relay := preload("res://ui/story/recruit_relay.gd")
const CASES := {40: "xoay", 47: "bong", 52: "xu"}
var checks := 0
var failures := 0

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	var p := Player.new(Player.default_state())
	for stage: int in range(1, 53):
		var dog := str(CASES.get(stage, ""))
		if dog != "":
			ck(Relay.retrospective(p, stage).is_empty() and Relay.arrival_lines(p, dog).is_empty(), "future stage has no story")
		var reward := p.claim_stage(stage)
		if dog == "":
			ck(Relay.retrospective(p, stage).is_empty(), "non-relay stage")
			continue
		ck(str(reward.get("reward", {}).get("dog", "")) == dog, "authoritative first-clear grants the actual dog")
		var lines := Relay.arrival_lines(p, dog)
		ck(lines.size() == 2 and Relay.retrospective(p, stage).is_empty(), "first clear before acknowledgement")
		p.see("story:" + dog)
		var snap := p.state.duplicate(true)
		var mem := Relay.retrospective(p, stage)
		ck(mem.get("dog", "") == dog and mem.get("lines", []) == lines, "acknowledged memory")
		mem.lines.clear()
		ck(Relay.retrospective(p, stage).lines.size() == 2 and p.state == snap, "query is detached and non-mutating")
		var missing := Player.new(snap.duplicate(true))
		missing.state.dogs.erase(dog)
		ck(Relay.retrospective(missing, stage).is_empty(), "no owned dog despite progress/seen")
		missing = Player.new(snap.duplicate(true))
		missing.state.claimed = stage - 1
		ck(Relay.retrospective(missing, stage).is_empty(), "unearned despite owned/seen")
	ck(Relay.retrospective(p, 0).is_empty() and Relay.retrospective(p, 99).is_empty(), "out of range")
	ck(Relay.arrival_lines(p, "may").is_empty() and Relay.arrival_lines(p, "milo").is_empty(), "other story sources are untouched")
	print("PASS " if failures == 0 else "FAIL ", "Recruit relay ", checks - failures, "/", checks)
	quit(0 if failures == 0 else 1)
