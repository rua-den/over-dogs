extends SceneTree
## A single fresh real save: no claim_stage calls, no wallet edits, no clock advances.
const Pacing := preload("res://tools/balance/pacing.gd")
const Screen := preload("res://ui/battle_screen.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
var app: Control
var dir: String
var loss := 0
var grind := 0
var daily := false
var failed := false
var current_volume := 0.0
var fights := 0
var random := RandomNumberGenerator.new()
func _initialize() -> void:
	call_deferred("_run")

func frames() -> void:
	for j in 4: await process_frame

func mount_app() -> void:
	if app != null: app.free()
	app = preload("res://ui/main.tscn").instantiate()
	app.save_directory = dir
	app.today = func() -> String: return "2027-01-02"
	app.playtest_enabled = false
	root.add_child(app)
	await frames()

func play(n: int, cells: Array[int] = []) -> String:
	if app.battle == null or app.battle.stage.id!=n:
		app.go("map",{"stage":n})
		await frames()
		if app.screen.selected!=n or app.screen.fight_button.disabled:
			printerr("INVALID route ",n)
			return "error"
		app.screen.fight_button.pressed.emit()
		await frames()
	var b: Screen = app.battle
	b.finish_loading()
	b.set_process(false)
	if cells.size()>0:
		for i in cells.size():
			if b.formation[i] != cells[i]:
				b.tap_cell(b.formation[i])
				b.tap_cell(cells[i])
		if b.formation != cells:
			printerr("ILLEGAL placement")
			return "error"
	b.start_button.pressed.emit()
	b.skip_intro()
	b.set_speed(4)
	for step in 8000:
		if b.mode==Screen.Mode.RESULT: break
		b._process(.125)
	fights+=1
	if b.mode!=Screen.Mode.RESULT or b.board.mismatch()!="": return "error"
	var outcome := b.sim.outcome
	print("PLAY ",n," ",outcome," tick=",b.sim.tick," left=",b.sim.result().units_left," cells=",b.formation," levels=",app.player.state.team.map(func(id: String) -> int: return app.player.state.dogs[id].level)," rice=",app.player.state.rice," forge=",app.player.state.stone," meal=",app.player.state.meal.id)
	b.result_panel.list_button.pressed.emit()
	await frames()
	return outcome

# Loss recovery tries all 60 legal one-move alterations first then up to 300 reproducible layouts;
# at most three legal meal strategies before replays. Prediction never grants rewards/advances.
func candidate(n: int) -> Array:
	var proposed: Array = []
	var orig: Array[int]=[]
	orig.assign(app.state.formation.slice(0,app.player.team_for_stage(n).size()))
	proposed.append(orig.duplicate())
	for i in orig.size():
		for cell: int in range(15,30):
			if cell==orig[i]: continue
			var plan := orig.duplicate()
			var j:=orig.find(cell)
			if j>=0: plan[j]=orig[i]
			plan[i]=cell
			proposed.append(plan)
	for attempt in 300:
		var free:Array=range(15,30)
		var plan:Array[int]=[]
		for i in orig.size(): plan.append(free.pop_at(random.randi_range(0,free.size()-1)))
		proposed.append(plan)
	var s := Progression.stage_for_battle(n)
	var pm := Progression.foe_pm(n)
	var options: Array = [""] if not app.unlocked("meals") else ["","comnam","chao","xuong"]
	for meal: String in options:
		var virtual: Player = Player.new(app.player.state.duplicate(true),app.today)
		if meal!="": virtual.choose_meal(meal)
		var sq := virtual.squad_for_stage(n)
		for k in proposed.size():
			var probe:=DogBattle.create(s,proposed[k],sq,pm)
			probe.record_events=false
			if probe.run().outcome=="won":
				print("ALTERNATIVE ",n," meal=",meal," index=",k)
				return [meal,proposed[k]]
	return []

func _run() -> void:
	current_volume=Sfx.volume
	Sfx.volume=0
	random.seed=7307
	dir = "user://dev_earned_"+str(Time.get_ticks_usec())
	await mount_app()
	app.screen.name_edit.text="Vàng"
	app.screen.primary_button.pressed.emit()
	await frames()
	app.screen.primary_button.pressed.emit()
	await frames()
	app.screen.primary_button.pressed.emit()
	await frames()
	var to_stage:=mini(GameData.stage_count(),60)
	for n in range(1,to_stage+1):
		if app.player.state.claimed!=n-1:
			printerr("INVALID chain ",n)
			failed=true
			break
		# One day, one real chest after it actually unlocks. No special inventory, meal or gift injected.
		if not daily and app.unlocked("chest"):
			daily=app.player.claim_daily().ok
		if app.unlocked("level"): Pacing.spend(app.player,{})
		var outcome:=await play(n)
		if outcome=="lost":
			loss+=1
			var choice:=candidate(n)
			var spent:=0
			while choice.is_empty() and spent<3 and n>1:
				var replay:=await play(n-1)
				if replay!="won": break
				grind+=1
				spent+=1
				Pacing.spend(app.player,{})
				choice=candidate(n)
			if not choice.is_empty():
				if choice[0]!="": app.player.choose_meal(choice[0])
				outcome=await play(n,choice[1])
		if outcome!="won" or SaveStore.new(dir).load_state().player.claimed!=n:
			printerr("WALL stage=",n," outcome=",outcome," saved=",app.player.state.claimed)
			failed=true
			break
		if n in [20,30,40,50]:
			var before:Dictionary=app.player.state.duplicate(true)
			await mount_app()
			if before!=app.player.state: failed=true;break
			print("RELOAD ",n," SAME wallet/team/claims")
	print("EARNED result=",app.player.state.claimed,"/",to_stage," fights=",fights," first_lost=",loss," previous_stage_grind=",grind," days=1"," daily_chests=",int(daily),"")
	for node: Node in root.find_children("*","AudioStreamPlayer",true,false):
		(node as AudioStreamPlayer).stop()
		(node as AudioStreamPlayer).stream=null
	app.free()
	Sfx.volume=current_volume
	for f in 30: await process_frame
	for filename: String in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(filename))
	DirAccess.remove_absolute(dir)
	quit(1 if failed else 0)
