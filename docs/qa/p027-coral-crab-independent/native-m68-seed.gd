extends SceneTree
## Disposable native old actual M68 win → original SaveStore M69 seed.
## Prior synthetic canonical claims are explicitly fixture setup, not asserted organic wins.
const Pacing:=preload("res://tools/balance/pacing.gd")
const DAY:="2026-12-24"
const FORMS:=[[22,16,18,25,29],[17,16,27,19,18],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,20,24],[19,17,15,29,25]]
var failures:=0
func _initialize()->void: call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	if not ok:failures+=1;printerr("SEED_FAIL ",msg)
	return ok
func battle(n:int,p:Player,f:Array)->DogBattle:
	var cells:Array[int]=[];cells.assign(f.slice(0,p.squad_for_stage(n).size()))
	var b:=DogBattle.create(Progression.stage_for_battle(n),cells,p.squad_for_stage(n),Progression.foe_pm(n))
	if b==null:return null
	b.run()
	return b
func find_win(n:int,p:Player,first:Array=[])->Dictionary:
	var forms:Array=FORMS.duplicate(true)
	if not first.is_empty():forms.push_front(first)
	var rng:=RandomNumberGenerator.new();rng.seed=20261228+n
	for i:int in 120:
		var pool:Array[int]=[]
		pool.assign(range(15,30))
		for j:int in range(pool.size()-1,0,-1):
			var k:=rng.randi_range(0,j);var t:=pool[j];pool[j]=pool[k];pool[k]=t
		forms.append(pool.slice(0,5))
	var count:=0
	for raw:Array in forms:
		count+=1
		var b:=battle(n,p,raw)
		if b!=null and b.outcome=="won":
			return {"battle":b,"form":raw.duplicate(),"attempt":count}
	return {}
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("/tmp/") or FileAccess.file_exists(args[0].path_join("save.json")):
		quit(2);return
	var state:=SaveStore.default_state()
	var p:=Player.new(state.player,func():return DAY)
	ck(p.claim_daily().ok,"actual fixture daily reward")
	for n:int in range(1,68):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"legitimate prior synthetic fixture claim")
		for e:Dictionary in p.unseen_epilogues():p.see("epilogue:"+e.id)
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.name="Cua San Ho Web seed";p.state.imported=true;p.state.sound=false
	p.refresh_day()
	Pacing.spend(p,{})
	var first:=find_win(68,p)
	if not ck(not first.is_empty(),"actual natural M68 win with ordinary legitimate earned-wallet build"):
		quit(1);return
	var b:DogBattle=first.battle
	p.note_daily_fight(DAY,b);p.meal_fought()
	state.formation=first.form.duplicate();state.speed=1;state.battles=int(state.battles)+1
	var reward:=p.claim_stage(68)
	if not ck(reward.ok and p.state.claimed==68,"actual natural M68 canonical first claim"):
		quit(1);return
	# Spend only the actually earned reward through public Player methods,
	# never alter enemy/player stats directly.
	Pacing.spend(p,{})
	var next:=find_win(69,p,first.form)
	if not ck(not next.is_empty() and next.battle.outcome=="won","actual next M69 win on same legally prepared old roster"):
		quit(1);return
	var next_b:DogBattle=next.battle
	var store:=SaveStore.new(args[0]);ck(store.save_state(state)==OK,"actual old native SaveStore seed")
	var loaded:=SaveStore.new(args[0]).load_state()
	ck(not loaded.is_empty() and loaded.player.claimed==68,"native saved frontier68 reopens")
	var seed:=args[0].path_join(SaveStore.MAIN)
	var note={"m68":{"form":first.form,"ticks":b.tick,"result":b.result(),"actual_reward":reward},"m69":{"form":next.form,"ticks":next_b.tick,"result":next_b.result()},"seed_sha256":FileAccess.get_sha256(seed),"pre_claim":68,"stored_formation":state.formation,"team":p.state.team,"old_roster":p.state.dogs,"rice":p.state.rice,"stone":p.state.stone}
	var f:=FileAccess.open(args[0].path_join("route-proof.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify(note)+"\n");f.close()
	print("M69_NATIVE_SEED_PROOF ",JSON.stringify(note))
	print("PASS_CUA_SAN_HO_OLD_NATIVE_SEED" if failures==0 else "FAIL_CUA_SAN_HO_OLD_NATIVE_SEED")
	quit(0 if failures==0 else 1)
