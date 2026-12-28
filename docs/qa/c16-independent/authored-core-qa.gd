extends SceneTree
## Independent authorized singleton M91 canonical receipt test. All positive
## settlements use actual DogBattle.run() and exact older native M90 fixtures.
## Deliberately malformed proof/scalar tests are negative-only, no gameplay claim.
const DAY:="2026-12-27"
const FORM:Array[int]=[22,16,18,25,29]
const PM:=6631
var checks:=0
var failures:=0
var rows:Array=[]
func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
	return ok
func load_fixture(path:String,label:String)->Dictionary:
	var d:="user://c16-authored-core-"+label
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	ck(DirAccess.copy_absolute(path,ProjectSettings.globalize_path(d.path_join(SaveStore.MAIN)))==OK,"isolated exact old fixture copy")
	var s:=SaveStore.new(d).load_state()
	ck(not s.is_empty() and s.player.claimed==90 and s.version==5,"native valid old M90 v5")
	return s
func battle(p:Player,formation:Array[int]=FORM)->DogBattle:
	return DogBattle.create(Progression.stage_for_battle(91),formation,p.squad_for_stage(91),Progression.foe_pm(91))
func won(p:Player,formation:Array[int]=FORM)->DogBattle:
	var b:=battle(p,formation)
	if not ck(b!=null and b.gate_launch_valid() and not b.gate_receipt_consumed(),"canonical actual owned launch"):return null
	b.run()
	ck(b.outcome=="won" and b.reason=="elimination" and b.restoration_finished() and p.restoration_attempt_matches(91,b),"true canonical actual finite winning proof")
	return b
func exact_no_reward(p:Player,b:DogBattle,kind:String)->void:
	var before:=p.state.duplicate(true)
	var ra:=p.claim_stage(91,b) if kind=="claim" else p.replay_reward(91,b)
	ck(not ra.ok and p.state==before,"invalid or consumed proof mutation-free "+kind+" "+str(ra))
func negative(p:Player)->void:
	var stage:=Progression.stage_for_battle(91)
	var squad:=p.squad_for_stage(91)
	var b:=battle(p)
	ck(b!=null and b.gate_launch_valid() and not b.restoration_finished(),"real fresh launch not finished")
	exact_no_reward(p,b,"claim")
	ck(not b.consume_gate_receipt() and not b.gate_receipt_consumed(),"unfinished cannot consume native token")
	var preview:=DogBattle.setup_view(stage,FORM,squad,PM)
	ck(preview!=null and preview.outcome=="preview" and not preview.gate_launch_valid() and not preview.restoration_finished(),"actual preview is explicitly non-payable")
	exact_no_reward(p,preview,"claim")
	ck(not preview.consume_gate_receipt() and not preview.gate_receipt_consumed(),"preview cannot consume")
	var before:=p.state.duplicate(true)
	ck(not p.claim_stage(91).ok and p.state==before,"no proof rejected")
	var forged:=battle(p)
	forged.outcome="won";forged.reason="elimination";forged.tick=1
	ck(not forged.restoration_finished() and not forged.consume_gate_receipt(),"negative-only forged scalar cannot validate real native terminal")
	exact_no_reward(p,forged,"claim")
	var detached:=stage.duplicate(true);detached.name="Independent detached private proof"
	var d:=DogBattle.create(detached,FORM,squad,PM);ck(d!=null,"valid detached but noncanonical M91 name")
	if d!=null:
		d.run()
		ck(d.outcome=="won" and not p.restoration_attempt_matches(91,d),"different detached encounter cannot settle canonical M91")
		exact_no_reward(p,d,"claim")
	var off:=squad.duplicate(true);off[0].hp+=1
	var wrong:=DogBattle.create(stage,FORM,off,PM)
	ck(wrong!=null,"valid detached wrong owned build negative witness")
	if wrong!=null:
		wrong.run();ck(not p.restoration_attempt_matches(91,wrong),"noncanonical same IDs altered build rejected")
		exact_no_reward(p,wrong,"claim")
	var f:=b.restoration_formation();f[0]=15
	ck(b.restoration_formation()==FORM,"actual native captured formation getter immutable copy")
func natural_subset_loss_retry(p:Player)->void:
	var ids:Array=["vang","milo","lap"]
	var sq:=p.restoration_squad(91,ids)
	var stage:=Progression.stage_for_battle(91)
	var bad:Array[int]=[22,29,20]
	var good:Array[int]=[19,29,20]
	var a:=DogBattle.create(stage,bad,sq,PM)
	var b:=DogBattle.create(stage,good,sq,PM)
	if not ck(a!=null and b!=null,"actual legal owned temporary three-dog canonical native witness"):return
	a.run();b.run()
	ck(a.outcome=="lost" and a.reason=="elimination" and a.tick==82 and a.result().units_left==0 and a.restoration_finished() and p.restoration_attempt_matches(91,a),"same-power actual three-dog natural loss")
	ck(b.outcome=="won" and b.reason=="elimination" and b.tick==102 and b.result().units_left==2 and b.restoration_finished() and p.restoration_attempt_matches(91,b),"only Vàng22 to19 gives genuine native win")
	var before:=p.state.duplicate(true)
	exact_no_reward(p,a,"claim")
	ck(a.consume_gate_receipt() and a.gate_receipt_consumed() and not a.consume_gate_receipt() and p.state==before,"real lost terminal can consume one attempt, no reward or player mutation")
	# Retry positive native settlement in a cloned historical player, not the
	# actual full5 app fixture or a claimed user change.
	var clone:=Player.new(p.state.duplicate(true),func()->String:return DAY)
	var r:=clone.claim_stage(91,b)
	ck(r.ok and r.reward.rice==1920 and r.reward.stone==10 and b.gate_receipt_consumed() and clone.state.claimed==91 and p.state==before,"actual one-relocation retry claim exact, isolated clone")
	rows.append({"kind":"loss-recover-subset","ids":ids,"bad":{"formation":bad,"result":a.result()},"good":{"formation":good,"result":b.result()},"squad":JSON.stringify(sq).sha256_text()})
func first_and_replays(p:Player,profile:int)->void:
	var before:=p.state.duplicate(true)
	var b:=won(p)
	if b==null:return
	var r:=p.claim_stage(91,b)
	ck(r.ok and b.gate_receipt_consumed() and b.restoration_finished(),"one real first receipt consumes canonical terminal proof")
	ck(p.state.claimed==91 and p.state.rice==int(before.rice)+1920 and p.state.stone==int(before.stone)+10 and r.reward.rice==1920 and r.reward.stone==10,"actual first M91 exact wallet and progress")
	ck(r.reward.shards.is_empty() and r.reward.item=="" and r.reward.dog=="" and p.state.shards==before.shards and p.state.bag==before.bag and p.state.dogs==before.dogs and p.state.team==before.team,"no item/shard/dog/roster mutation")
	ck(p.state.seen.has("epilogue:bua-com-chung") and not p.state.seen.has("epilogue:loi-xom-mo-lai") and p.unseen_epilogues().size()==1 and p.unseen_epilogues()[0].id=="loi-xom-mo-lai","exact new singleton ending pending once; M90 remains read")
	exact_no_reward(p,b,"claim");exact_no_reward(p,b,"replay")
	ck(not b.consume_gate_receipt(),"native consumed token cannot consume a second time")
	p.see("epilogue:loi-xom-mo-lai")
	ck(p.unseen_epilogues().is_empty() and p.max_open_stage()==91,"exact finite acknowledged M91 frontier")
	rows.append({"profile":profile,"kind":"first","result":b.result(),"reward":r.reward,"state_sha":JSON.stringify(p.state).sha256_text()})
	if profile!=0:return
	var p0:=p.state.duplicate(true)
	for i:int in range(10):
		var q:=won(p)
		if q==null:return
		var rr:=p.replay_reward(91,q)
		ck(rr.ok and rr.reward=={"rice":576,"stone":3} and q.gate_receipt_consumed(),"fresh real replay exact576+3 "+str(i))
		ck(int(p.refresh_day().replays)==i+1 and p.state.rice==int(p0.rice)+(i+1)*576 and p.state.stone==int(p0.stone)+(i+1)*3,"one quota per true replay")
		exact_no_reward(p,q,"replay")
		rows.append({"kind":"replay","index":i,"result":q.result(),"reward":rr.reward})
	var cap_before:=p.state.duplicate(true)
	var cap:=won(p)
	var denied:=p.replay_reward(91,cap)
	ck(not denied.ok and denied.reason=="cap" and cap.gate_receipt_consumed() and p.state==cap_before,"valid cap terminal consumes with no reward/state")
	exact_no_reward(p,cap,"replay")
	ck(p.state.dogs==p0.dogs and p.state.team==p0.team and p.state.shards==p0.shards and p.state.bag==p0.bag,"all old roster/gear/shards/inventory unchanged over cap")
	var invalid_clock:=Player.new(p0.duplicate(true),func()->String:return "")
	var bad:=won(invalid_clock)
	var saved:=invalid_clock.state.duplicate(true)
	var no_clock:=invalid_clock.replay_reward(91,bad)
	ck(not no_clock.ok and no_clock.reason=="clock" and bad.gate_receipt_consumed() and invalid_clock.state==saved,"real valid terminal with unavailable clock consumes once/no pay")
	exact_no_reward(invalid_clock,bad,"replay")
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var home:=OS.get_environment("XDG_DATA_HOME").simplify_path()
	if args.size()!=5 or not home.get_file().begins_with("c16-authored-core-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):quit(2);return
	ck(GameData.stage_count()==91 and GameData.stage(92).is_empty() and Progression.foe_pm(91)==PM,"exact singleton authored stage 91 scaling")
	var c:=GameData.stage(91)
	ck(c.goal=="eliminate" and c.chapter==16 and c.gate_routes=={"gates":[11,13],"plates":[15,19],"initial":"left"} and c.first_clear_epilogue.id=="loi-xom-mo-lai","exact authored M91 data")
	var unread:=load_fixture(args[4],"unread")
	var blocked:=Player.new(unread.player,func()->String:return DAY)
	ck(blocked.frontier_story_pending() and blocked.max_open_stage()==90,"actual unread M90 old story gate")
	var bp:=won(blocked)
	exact_no_reward(blocked,bp,"claim")
	ck(not bp.gate_receipt_consumed(),"unread canonical proof not consumed or paid before acknowledgment")
	for i:int in range(3):
		var s:=load_fixture(args[i+1],str(i))
		var p:=Player.new(s.player,func()->String:return DAY)
		ck(not p.frontier_story_pending() and p.max_open_stage()==91,"old read M90 optional frontier opens")
		if i==0:
			negative(p)
			natural_subset_loss_retry(p)
		first_and_replays(p,i)
	var f:=FileAccess.open(args[0],FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failures":failures,"rows":rows})+"\n");f.close()
	print("%s C16_AUTHORED_CORE checks=%d failed=%d actual_receipts=%d"%["PASS" if failures==0 else "FAIL",checks,failures,rows.size()])
	quit(0 if failures==0 else 1)
