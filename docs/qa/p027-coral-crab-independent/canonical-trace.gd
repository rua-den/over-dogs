extends SceneTree
## Independent actual old/candidate canonical stage and combat trace for regular Cua San Hô only.
## Synthetic legal prior claims; actual DogBattle events, rewards and SaveStore; no injected wins.
const Pacing:=preload("res://tools/balance/pacing.gd")
const DAY:="2026-12-24"
const STAGES:=[67,68,69,70,71,72,73,74,75]
const COUNTS:=[2,2,2,1,2,2,1,2,2]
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
		if n<=78:Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"synthetic valid prior claim M%d"%n)
		for e:Dictionary in p.unseen_epilogues():p.see("epilogue:"+e.id)
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.name="Cua San Ho trace";p.state.imported=true;p.state.sound=false
	p.refresh_day()
	state.speed=1
	return state

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var home:=OS.get_environment("XDG_DATA_HOME").simplify_path()
	if args.size()!=2 or not args[0].is_absolute_path() or args[1] not in ["kiln-crab","cua-san-ho"] or not home.get_file().begins_with("crab-trace-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):
		printerr("FAIL isolated native trace arguments");quit(2);return
	var expected:String=args[1]
	var actor:=GameData.foe("cua-san-ho")
	ck(actor.art==expected and actor.tag=="shell" and actor.hp==170 and actor.power==19 and actor.speed==90 and actor.range==1 and actor.pattern=="near" and actor.shell,"exact selected actor initial art and actual combat identity")
	ck(GameData.foe("cua-gom").art=="kiln-crab" and GameData.foe("cua-da").art=="kiln-crab" and GameData.foe("cua-sat").art=="kiln-crab" and GameData.foe("cua-dong").art=="cua-dong","Cua Gốm and boss Cua Đá Cổ never relinked")
	var want_note:="Tạm dùng atlas Cua Gốm; chưa có sprite san hô." if expected=="kiln-crab" else "Cua San Hô v001 · atlas Idle riêng, 4 hướng × 2 pose; chưa có Run/Bite riêng."
	ck(actor.art_note==want_note,"exact original/approved selected actor note before trace")
	var found:Array[int]=[]
	var counts:Array[int]=[]
	for n:int in range(1,GameData.stage_count()+1):
		var placement:Array=GameData.stage(n).foes.filter(func(f):return f.foe=="cua-san-ho")
		if not placement.is_empty():
			found.append(n);counts.append(placement.size())
	ck(found==STAGES and counts==COUNTS and counts.reduce(func(a,b):return a+b,0)==16,"exact 9 canonical stage starts, 16 placements")
	var rows:Array=[]
	for n:int in found:
		var legal:=0
		for raw:Array in FORMS:
			if legal==3:break
			var state:=fixture(n)
			var p:=Player.new(state.player,func():return DAY)
			var st:=Progression.stage_for_battle(n)
			var squad:=p.squad_for_stage(n)
			var form:Array[int]=[];form.assign(raw.slice(0,squad.size()))
			var sim:=DogBattle.create(st,form,squad,Progression.foe_pm(n))
			if sim==null:continue
			var witnesses:=0
			for u:DogUnit in sim.units:
				if u.roster_id=="cua-san-ho":
					witnesses+=1;ck(u.art==expected,"actual regular actor initialized with exact selected art")
				if u.roster_id in ["cua-gom","cua-da"]:ck(u.art=="kiln-crab","actual old crab boss or Cua Gốm unchanged")
			ck(witnesses==COUNTS[found.find(n)],"all canonical initial placement actors present")
			sim.run()
			var result:=sim.result()
			ck(result.outcome in ["won","lost"] and not sim.events.is_empty(),"actual finite battle outcome")
			var normalized:=st.duplicate(true)
			for foe:Dictionary in normalized.foes:
				if foe.id=="cua-san-ho":
					ck(foe.art==expected,"actual encounter exact selected art")
					foe.art="__regular-cua-san-ho-presentation-only__"
			var final_units:Array=[]
			for u:DogUnit in sim.units:
				var unit_art:String=u.art
				if u.roster_id=="cua-san-ho":
					ck(unit_art==expected,"real native selected actor art")
					unit_art="__regular-cua-san-ho-presentation-only__"
				final_units.append({"id":u.id,"roster":u.roster_id,"art":unit_art,"cell":u.cell,"hp":u.hp,"shield":u.shield,"gauge":u.gauge,"focus":u.focus,"windup":u.windup})
			p.note_daily_fight(DAY,sim)
			p.meal_fought()
			state.battles=int(state.battles)+1
			var receipt:Dictionary={}
			if result.outcome=="won":receipt=p.claim_stage(n);ck(receipt.ok,"actual winning stage receipt")
			var dir:="user://crab-trace-%d-%d-%d"%[OS.get_process_id(),n,legal]
			ck(not FileAccess.file_exists(dir.path_join(SaveStore.MAIN)),"no previous trace save")
			var store:=SaveStore.new(dir)
			ck(store.save_state(state)==OK,"real isolated SaveStore write")
			var loaded:=SaveStore.new(dir).load_state()
			ck(not loaded.is_empty(),"actual SaveStore load")
			rows.append({"stage":n,"case":legal,"encounter":normalized,"formation":form,"squad":squad,"events":sim.events,"result":result,"final_units":final_units,"receipt":receipt,"persisted":loaded,"save_sha256":FileAccess.get_sha256(dir.path_join(SaveStore.MAIN))})
			legal+=1
		ck(legal==3,"three distinct actual legal formations M%d"%n)
	ck(rows.size()==27,"all actual stage trace rows")
	var f:=FileAccess.open(args[0],FileAccess.WRITE)
	if f==null:quit(1);return
	f.store_string(JSON.stringify(rows)+"\n");f.close()
	print("%s Cua San Ho campaign trace: %d actual bouts; %d failures;9 stages/16 initial placements; exact event/result/reward/save payload"%["PASS" if fail==0 else "FAIL",rows.size(),fail])
	quit(0 if fail==0 else 1)
