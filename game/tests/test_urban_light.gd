extends SceneTree
## Lamp shortest-path tie preference and actual first new-stage playback.
const Screen := preload("res://ui/battle_screen.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
var passed := 0
var failed := 0

func _initialize() -> void: call_deferred("_run")
func ck(ok: bool, why: String) -> void:
	if ok: passed += 1
	else: failed += 1; printerr("FAIL urban/light: ",why)

func fixture() -> Player:
	var p := Player.new(Player.default_state(),func() -> String: return "2026-12-24")
	p.claim_daily()
	for n: int in range(1,64):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok, "canonical reward constraint %d"%n)
		if n==60: p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p

func turn(b: DogBattle, actor: int) -> Dictionary:
	for u in b.units: u.gauge=1000 if u.id==actor else 0
	b.step()
	return b.events.back()

func geometry() -> void:
	var dog := {"id":"a","hp":300,"power_m":10000,"speed":1,"range":1,"armor_pm":1000,"skill":{},"skill_pm":1000,"set4":"","start_gauge":0}
	var foe := {"id":"buom-den","cell":7,"hp":300,"power":10,"speed":1,"range":1,"pattern":"weak"}
	var stage := {"id":"lamp","goal":"eliminate","foes":[foe],"light_cells":[5]}
	var light := DogBattle.create(stage,[20],[dog],1000)
	var dark_stage := stage.duplicate(true); dark_stage.erase("light_cells")
	var dark := DogBattle.create(dark_stage,[20],[dog],1000)
	var first:=turn(light,1)
	turn(dark,1)
	ck(light.units[1].cell==6 and dark.units[1].cell==12 and first.effects[0].get("source")=="lamp","lamp actually changes equally-short legal step")
	var visited := {}
	visited[7] = true
	visited[6] = true
	var attacked := false
	for n in range(5):
		var e := turn(light,1)
		if e.kind == "attack": attacked=true; break
		ck(not visited.has(light.units[1].cell),"no lamp-induced static path cycle")
		visited[light.units[1].cell] = true
	ck(attacked,"lamp lure still reaches attack in bounded shortest path")
	var blocked := stage.duplicate(true); blocked.blocked_cells=[6]
	var wall:=DogBattle.create(blocked,[20],[dog],1000)
	turn(wall,1)
	ck(wall.units[1].cell==12,"unavailable light tile cannot be entered")
	var plain := stage.duplicate(true); plain.foes[0].id="ordinary"
	var unrelated:=DogBattle.create(plain,[20],[dog],1000)
	turn(unrelated,1)
	ck(unrelated.units[1].cell==12,"other foe IDs are unaffected")
	var attack_stage:=stage.duplicate(true); attack_stage.foes[0].range=8
	var attack:=DogBattle.create(attack_stage,[20],[dog],1000)
	var direct := turn(attack,1)
	ck(direct.kind=="attack" and attack.units[1].cell==7,"real attack takes priority over lamp")
	for bad: Variant in [[30],[5,5],[],[3.5],"5"]:
		var invalid:=stage.duplicate(true); invalid.light_cells=bad
		ck(not DogBattle.check(invalid,[20],[dog],1000).is_empty(),"invalid lamps rejected")
	var conflict:=stage.duplicate(true); conflict.blocked_cells=[5]
	ck(not DogBattle.check(conflict,[20],[dog],1000).is_empty(),"lamp on obstacle rejected")

func _run() -> void:
	geometry()
	var p:=fixture()
	ck(GameData.validate().is_empty(),"valid catalog %s"%[GameData.validate()])
	var stage:=Progression.stage_for_battle(64)
	ck(stage.name=="Chợ sớm" and GameData.stage(64).chapter==8 and stage.light_cells.size()==4,"authored urban chapter")
	var squad:=p.squad_for_stage(64)
	var pm:=Progression.foe_pm(64)
	var formation: Array[int]=[22,16,18,25,29]
	var ref:=DogBattle.create(stage,formation,squad,pm)
	ref.run()
	ck(ref.outcome=="won","earned-budget stage64 can be won")
	var lamps:=0
	for e: Dictionary in ref.events:
		for f: Dictionary in e.effects:
			if f.get("source")=="lamp":
				lamps+=1
				ck(f.kind=="move" and LateTerrain.distance(f.from,f.to)==1 and stage.light_cells.any(func(x:int)->bool:return LateTerrain.distance(x,f.to)<=1),"lure is a single legal marked-adjacent step")
	ck(lamps>0,"natural lamp path exercised")
	var no_lamp:=stage.duplicate(true); no_lamp.erase("light_cells")
	var dark:=DogBattle.create(no_lamp,formation,squad,pm); dark.run()
	var lit_steps:=ref.events.filter(func(e:Dictionary)->bool:return e.actor in [7,8] and e.kind=="move")
	var dark_steps:=dark.events.filter(func(e:Dictionary)->bool:return e.actor in [7,8] and e.kind=="move")
	var steps := func(events:Array) -> Array:
		var moves: Array = []
		for e: Dictionary in events:
			for f: Dictionary in e.effects:
				if f.kind=="move" and f.unit==e.actor: moves.append([e.actor,f.from,f.to])
		return moves
	var lit_routes:Array=steps.call(lit_steps); var dark_routes:Array=steps.call(dark_steps)
	ck(lit_routes!=dark_routes,"authored formation actual Bướm routes differ (ignores metadata)")
	print("MARKET_ROUTE lit=",lit_routes," dark=",dark_routes)
	print("MARKET ticks=",ref.tick," result=",ref.outcome," lure steps=",lamps)
	root.size = Vector2i(390,844)
	var host:=Control.new(); root.add_child(host); host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var saved_volume:=Sfx.volume; Sfx.volume=0.0
	for speed: int in [1,2,4]:
		var b:=Screen.new(); host.add_child(b); b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.build(stage,formation,squad,pm,speed,host)
		for f in 4: await process_frame
		b.finish_loading()
		for f in 3: await process_frame
		b.set_process(false); b.start_button.pressed.emit(); b.skip_intro(); b.set_speed(speed)
		for frame: int in 8400:
			if b.mode==Screen.Mode.RESULT: break
			b._process(.125)
		ck(b.mode==Screen.Mode.RESULT and b.sim.result()==ref.result() and b.sim.events==ref.events and b.board.mismatch()=="","native UI exact replay speed %d"%speed)
		print("MARKET_UI speed=",speed," result=",b.sim.outcome," tick=",b.sim.tick," mismatch=",b.board.mismatch())
		host.remove_child(b); b.free()
		await process_frame
	var reward:=p.claim_stage(64)
	ck(reward.ok and reward.reward.rice==1380 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={},"64 reward without phantom item or dog")
	ck(not p.claim_stage(64).ok,"no duplicate clear")
	Sfx.volume=saved_volume
	host.free()
	for i in 4: await process_frame
	print("%s urban/light %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
