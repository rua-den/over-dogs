extends SceneTree
## Compare canonical input/output of all 11 authored stages carrying Châu chấu.
## Fixture progression is synthetic, fights/events/results are real; separate save.
## Only the one allowed art string is normalized in serialized encounter AFTER simulation.
const Pacing:=preload("res://tools/balance/pacing.gd")
const DAY:="2026-12-24"
const STAGES:=[41,42,43,44,45,46,47,48,49,50,52]
const FORMS:=[[17,16,27,19,18],[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,20,24],[19,17,15,29,25]]
var fail:=0

func _initialize()->void:
	run.call_deferred()

func ck(ok:bool,label:String)->bool:
	if not ok:fail+=1;printerr("FAIL ",label)
	return ok

func fixture(stage_n:int)->Dictionary:
	var state:=SaveStore.default_state()
	var p:=Player.new(state.player,func():return DAY)
	p.claim_daily()
	for n:int in range(1,stage_n):
		if n<=60:Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"synthetic valid prior claim M%d"%n)
		for e:Dictionary in p.unseen_epilogues():p.see("epilogue:"+e.id)
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.name="Grasshopper trace";p.state.imported=true;p.state.sound=false
	p.refresh_day()
	state.speed=1
	return state

func choose(n:int,st:Dictionary,squad:Array[Dictionary])->Dictionary:
	var forms:Array=FORMS.duplicate(true)
	for raw:Array in forms:
		var form:Array[int]=[];form.assign(raw.slice(0,squad.size()))
		var sim:=DogBattle.create(st,form,squad,Progression.foe_pm(n))
		if sim==null:continue
		sim.run()
		return {"sim":sim,"formation":form}
	ck(false,"no legal real formation")
	return {}

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var home:=OS.get_environment("XDG_DATA_HOME").simplify_path()
	if args.size()!=2 or not args[0].is_absolute_path() or args[1] not in ["beetle","chau-chau"] or not home.get_file().begins_with("grasshopper-trace-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):
		printerr("FAIL isolated native trace arguments");quit(2);return
	var expected:String=args[1]
	var allowed_note:="Tạm dùng atlas bọ sừng; chưa có tranh châu chấu" if expected=="beetle" else "Châu chấu v001 · atlas Idle riêng, 4 hướng × 2 pose; chưa có Run/Bite riêng."
	var actor:=GameData.foe("chau-chau")
	ck(actor.art==expected and actor.art_note==allowed_note,"exact one selected actor source before trace")
	var found:Array[int]=[]
	var spawn_count:=0
	for n:int in range(1,GameData.stage_count()+1):
		if GameData.stage(n).foes.any(func(f):return f.foe=="chau-chau"):
			found.append(n)
			spawn_count+=GameData.stage(n).foes.filter(func(f):return f.foe=="chau-chau").size()
	ck(found==STAGES and spawn_count==20,"exact eleven canonical stage starts, twenty spawns")
	var rows:Array=[]
	for n:int in found:
		var state:=fixture(n)
		var p:=Player.new(state.player,func():return DAY)
		var st:=Progression.stage_for_battle(n)
		var squad:=p.squad_for_stage(n)
		var chosen:=choose(n,st,squad)
		if chosen.is_empty():continue
		var sim:DogBattle=chosen.sim
		var result:=sim.result()
		var normalized:=st.duplicate(true)
		for foe:Dictionary in normalized.foes:
			if foe.id=="chau-chau":
				ck(foe.art==expected,"actual encounter exact selected art")
				foe.art="__chau-chau-presentation-only__"
		var final_units:Array=[]
		for u:DogUnit in sim.units:
			var unit_art:String=u.art
			if u.roster_id=="chau-chau":
				ck(unit_art==expected,"real native actor art from encounter")
				unit_art="__chau-chau-presentation-only__"
			final_units.append({"id":u.id,"roster":u.roster_id,"art":unit_art,"cell":u.cell,"hp":u.hp,"shield":u.shield,"gauge":u.gauge,"focus":u.focus,"windup":u.windup})
		# Same existing domain reward/daily/meal operations as the real campaign route.
		# No fabricated victory. Only the returned real engine result can grant loot.
		p.note_daily_fight(DAY,sim)
		p.meal_fought()
		state.battles=int(state.battles)+1
		var receipt:Dictionary={}
		if result.outcome=="won":receipt=p.claim_stage(n)
		var dir:="user://grasshopper-trace-%d-%d"%[OS.get_process_id(),n]
		ck(not FileAccess.file_exists(dir.path_join(SaveStore.MAIN)),"no previous trace save")
		var store:=SaveStore.new(dir)
		ck(store.save_state(state)==OK,"real isolated SaveStore write")
		var loaded:=SaveStore.new(dir).load_state()
		ck(not loaded.is_empty(),"actual SaveStore load")
		rows.append({"stage":n,"encounter":normalized,"formation":chosen.formation,"squad":squad,"events":sim.events,"result":result,"final_units":final_units,
			"receipt":receipt,"persisted":loaded,"save_sha256":FileAccess.get_sha256(dir.path_join(SaveStore.MAIN))})
	ck(rows.size()==11,"all real stage trace rows")
	var f:=FileAccess.open(args[0],FileAccess.WRITE)
	if f==null:quit(1);return
	f.store_string(JSON.stringify(rows)+"\n");f.close()
	print("%s Grasshopper campaign trace: %d actual bouts; %d failures; exact event/result/reward/save comparison payload"%["PASS" if fail==0 else "FAIL",rows.size(),fail])
	quit(0 if fail==0 else 1)
