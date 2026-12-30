extends SceneTree
## Native BattleScreen playback, 3 stages × 3 speeds. This bypasses player clicks on the map;
## the separate gate/save seam test owns map→epilogue→start/reload. No human/phone claims.
const Screen := preload("res://ui/battle_screen.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
var checks := 0
var failed := 0
var host: Control

func _initialize() -> void: call_deferred("_run")
func ck(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL floodplain/route: ",why)

func fixture() -> Player:
	var p := Player.new(Player.default_state(),func() -> String: return "2026-12-24")
	p.claim_daily()
	for n: int in range(1,61):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok, "earned-state fixture receipt %d" % n)
	p.see("epilogue:vet-sang-sau-gieng-co")
	return p

func field(e: Dictionary, kind: String) -> Dictionary:
	for f: Dictionary in e.effects:
		if f.kind == kind: return f
	return {}

func _run() -> void:
	var owner := fixture()
	root.size = Vector2i(390,844)
	host=Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var saved_volume := Sfx.volume
	Sfx.volume=0.0
	var last := GameData.stage_count()
	ck(last >= 63 and GameData.stage(last+1).is_empty(), "no empty next stage")
	for n: int in range(61,64):
		Pacing.spend(owner,{})
		var stage:=Progression.stage_for_battle(n)
		ck(stage.get("id") == n and GameData.stage(n).chapter == 7, "authored route stage %d" % n)
		var formation: Array[int]=[15,19,17,25,29]
		if n==62: formation = [18,19,23,24,29]
		if n==63: formation = [22,16,18,29,25]
		var squad:=owner.squad_for_stage(n)
		var pm:=Progression.foe_pm(n)
		var ref:=DogBattle.create(stage,formation,squad,pm)
		ref.run()
		ck(ref.outcome=="won", "legal spending fixture wins %d (ticks %d)" % [n,ref.tick])
		var warned:=0
		var lunged:=0
		var locked:=-1
		var wind_tick:=-1
		var current:=0
		for e: Dictionary in ref.events:
			if e.kind=="net_warn":
				var marker:=field(e,"net_column")
				ck(locked<0 and not marker.is_empty() and marker.from==-1 and marker.to>=0 and marker.to<5,"telegraph locks a single column")
				locked=int(marker.to); wind_tick=e.tick; warned+=1
			elif e.kind=="net_surge":
				var marker:=field(e,"net_column")
				ck(marker.from == locked and marker.to == -1 and int(e.tick)>wind_tick,"non-instant strike reuses previous column")
				locked=-1; lunged+=1
			for effect: Dictionary in e.effects:
				if effect.get("source")=="current": current+=1
		if n==63: ck(warned>=lunged and lunged>0,"real boss tells and strikes")
		for speed: int in [1,2,4]:
			var b:=Screen.new()
			host.add_child(b)
			b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.build(stage,formation,squad,pm,speed,host)
			for f in 4: await process_frame
			b.finish_loading()
			for f in 3: await process_frame
			b.set_process(false)
			b.start_button.pressed.emit(); b.skip_intro(); b.set_speed(speed)
			var saw_mark := false
			for frame: int in 8400:
				if b.mode==Screen.Mode.RESULT: break
				b._process(.125)
				if n==63 and not saw_mark:
					for tok in b.board.tokens:
						if tok.shown_hp>0 and tok.shown_net_column>=0:
							var danger: Array[int]=b.board.danger_cells()
							var col: int = tok.shown_net_column
							ck(range(6).all(func(row_id:int)->bool: return danger.has(row_id*5+col)),"V warns entire marked column")
							saw_mark=true
							break
			ck(n!=63 or saw_mark,"visible boss V telegraph at UI speed %d" % speed)
			ck(b.mode==Screen.Mode.RESULT and b.sim.result()==ref.result() and b.sim.events==ref.events and b.board.mismatch()=="","native UI speed %d stage%d replays exact state/events" % [speed,n])
			print("RIVER_UI stage=",n," speed=",speed," outcome=",b.sim.outcome," tick=",b.sim.tick," ev=",ref.events.size()," pushes=",current," V_warns=",warned," surges=",lunged," mismatch=",b.board.mismatch())
			host.remove_child(b); b.free()
			await process_frame
		var r := owner.claim_stage(n)
		ck(r.ok and r.reward.rice==100+20*n and r.reward.stone==10 and r.reward.item=="" and r.reward.tier==0 and r.reward.shards=={},"one authored reward and no phantom tier4/dog: %d" % n)
		ck(not owner.claim_stage(n).ok,"same stage not reissued: %d" % n)
	Sfx.volume=saved_volume
	host.free()
	for i in 4: await process_frame
	print("%s floodplain/route %d/%d"%["PASS" if failed==0 else "FAIL",checks-failed,checks])
	quit(0 if failed==0 else 1)
