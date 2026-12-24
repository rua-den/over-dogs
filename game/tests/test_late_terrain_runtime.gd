extends SceneTree
## Exercise actual DogBattle rule hooks and trace. These isolated fixtures are not campaign progress.
var checks := 0
var fails := 0

func eq(a: Variant, b: Variant, name: String) -> void:
	checks += 1
	if a != b:
		fails += 1
		printerr("FAIL %s: %s != %s" % [name, str(a), str(b)])

func dog(id: String, skill_kind: String = "", r: int = 3) -> Dictionary:
	var skill := {} if skill_kind == "" else {"kind": skill_kind, "every": 3, "first": 1}
	return {"id": id, "hp": 1000, "power_m": 45000, "speed": 1, "range": r, "armor_pm": 1000, "skill_pm": 1000, "skill": skill, "set4": "", "start_gauge": 0}

func foe(id: String, cell: int, r: int = 3) -> Dictionary:
	return {"id": id, "name": id, "art": "rat", "tag": "rat", "hp": 1000, "power": 31, "speed": 1, "range": r, "pattern": "near", "cell": cell}

func battle(squad: Array[Dictionary], cells: Array[int], foes: Array[Dictionary], extra: Dictionary = {}) -> DogBattle:
	var s := {"id": "fixture", "goal": "eliminate", "foes": foes}
	s.merge(extra, true)
	return DogBattle.create(s, cells, squad, 1000)

func act(b: DogBattle, id: int) -> Dictionary:
	for unit in b.units:
		unit.gauge = 1000 if unit.id == id else 0
	var start := b.events.size()
	b.step()
	eq(b.events.size(), start+1, "single event")
	return b.events[start] if b.events.size() > start else {}

func _init() -> void:
	# Concealed foe two squares away; ranged dog advances instead of parking within nominal range.
	var b := battle([dog("a")], [22], [foe("hidden",12)], {"conceal_cells":[12]})
	var ev := act(b,0)
	eq(ev.kind,"move","hidden enemy out of sight")
	eq(b.units[0].cell,17,"ranged dog advances to adjacent square")
	eq(b.units[1].hp,1000,"no illegal distant hit")
	ev=act(b,0)
	eq(ev.kind,"attack","target seen from adjacent")
	eq(b.units[1].hp<1000,true,"real hit")
	# Concealed ally likewise can't be direct focus target from afar.
	b=battle([dog("a")],[22],[foe("rat",12)],{"conceal_cells":[22]})
	b.units[1].focus=0
	ev=act(b,1)
	eq(ev.kind,"move","focused hidden ally inaccessible")
	eq(b.units[1].cell,17,"foe approaches adjacent")
	eq(b.units[0].hp,1000,"focus doesn't bypass conceal")
	# Explicit-reach direct talents cannot teleport toward hidden target beyond one.
	for skill: String in ["dig","leap","trick","herd","nip","mark","bark","guard"]:
		b=battle([dog("a",skill)],[22],[foe("hidden",12)],{"conceal_cells":[12]})
		ev=act(b,0)
		eq(ev.kind,"move","direct %s respects conceal" % skill)
		eq(b.units[1].hp,1000,"no distant damage / %s" % skill)
		eq(b.units[0].cell,17,"pursuit / %s" % skill)
		ev=act(b,0)
		eq(ev.kind,"skill","adjacent permits %s" % skill)
	# Splash may hit hidden target indirectly.
	b=battle([dog("a","bark")],[22],[foe("main",12),foe("hidden",11)],{"conceal_cells":[11]})
	ev=act(b,0)
	eq(ev.target,1,"visible direct target")
	eq(b.units[2].hp<1000,true,"indirect splash allowed")
	# Darkness: effective range recorded only on battle units; original source unchanged.
	var squad: Array[Dictionary]=[dog("a","",3),dog("b","",1)]
	var mobs: Array[Dictionary]=[foe("rat",12,2)]
	b=battle(squad,[22,20],mobs,{"range_penalty":1})
	eq(b.units[0].range,2,"normal dog range reduced once")
	eq(b.units[1].range,1,"melee floor")
	eq(b.units[2].range,1,"enemy range reduced")
	eq(squad[0].range,3,"source dog unchanged")
	eq(mobs[0].range,2,"source foe unchanged")
	var normal:=battle(squad,[22,20],mobs)
	eq(normal.units[0].range,3,"other encounter normal range")
	eq(normal.units[1].range,1,"other encounter melee")
	eq(normal.units[2].range,2,"other encounter foe unchanged")
	ev=act(b,0)
	eq(ev.kind,"attack","darkness range3→2 allows two cells")
	# Scare selects two, with id tie break; occupied/back edge don't displace.
	var rules := {"actor":"bu-nhin-rom","first_actor_turn":3,"repeat_actor_turns":3,"distance":3,"max_targets":2,"retreat_cells":1}
	var scare := {"scare":rules}
	b=battle([dog("a"),dog("b"),dog("c")],[17,16,18],[foe("bu-nhin-rom",12)],scare)
	var boss:=b.units[3]
	boss.acts=2
	ev=act(b,3)
	eq(ev.kind,"scare","scheduled scare instead of strike")
	eq(ev.target,0,"closest first")
	eq(b.units[0].cell,22,"first retreats")
	eq(b.units[1].cell,21,"tie lower id retreats")
	eq(b.units[2].cell,18,"at most two targets")
	eq(b.units[0].hp,1000,"scare has no damage")
	eq(ev.effects.size(),2,"two push effects")
	eq(ev.effects[0].kind,"push","existing replay contract")
	boss.acts=3
	ev=act(b,3)
	eq(ev.kind=="scare",false,"non-scheduled turn normal")
	boss.acts=5
	ev=act(b,3)
	eq(ev.kind,"scare","repeat on actor turn6")
	# Target #0 at 17 can't retreat because #1 at 22 (no swap).
	b=battle([dog("a"),dog("b"),dog("c")],[17,22,18],[foe("bu-nhin-rom",12)],scare)
	b.units[3].acts=2
	ev=act(b,3)
	eq(b.units[0].cell,17,"blocked by ally")
	eq(b.units[1].cell,27,"second still retreats")
	# If closest valid targets are absent (all out of radius or concealed), consumes turn alone.
	b=battle([dog("a")],[27],[foe("bu-nhin-rom",2)],scare)
	b.units[1].acts=2
	ev=act(b,1)
	eq(ev.kind,"scare","no eligible target still consumes")
	eq(ev.effects.size(),0,"no fabricated push")
	# Validate malformed extension on actual creation path without trying to run it.
	var source := {"id":50,"goal":"eliminate","foes":[foe("rat",12)],"scare":rules}
	eq(DogBattle.check(source,[22],[dog("a")],1000).is_empty(),false,"absent boss rejected")
	source.scare = {}
	eq(DogBattle.check(source,[22],[dog("a")],1000).is_empty(),false,"empty config rejected")
	source.erase("scare")
	source.conceal_cells=[30]
	eq(DogBattle.check(source,[22],[dog("a")],1000).is_empty(),false,"bad terrain rejected")
	source.erase("conceal_cells")
	source.range_penalty=2
	eq(DogBattle.check(source,[22],[dog("a")],1000).is_empty(),false,"bad darkness rejected")
	if fails == 0:
		print("PASS late terrain runtime %d checks (actual DogBattle isolated mechanics)" % checks)
	else:
		printerr("FAILED late terrain runtime %d/%d" % [fails,checks])
	quit(1 if fails else 0)
