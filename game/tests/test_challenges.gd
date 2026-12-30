extends SceneTree
## Side module contract: real battle engine, including losses/replays; no fake wins
## or rewards claimed against campaign save. UI/persistence tested by integrating lane.
const Ch := preload("res://meta/challenges.gd")
const Lib := preload("res://tools/balance/lib.gd")
const TEAM := ["vang","muc","bap","lap","milo"]
const FORM: Array[int] = [17,16,27,19,18]
var checks:=0
var fails:=0

func ck(ok: bool, why: String) -> void:
	checks+=1
	if not ok:
		fails+=1;printerr("FAIL ",why)

func sim(stage: Dictionary, units: Array[Dictionary], formation: Array[int]=FORM) -> DogBattle:
	var battle:=DogBattle.create(stage,formation,units,stage.foe_pm)
	if battle:
		battle.record_events=false
		battle.run()
	return battle

func _initialize() -> void:
	var units: Array[Dictionary]=[]
	for id: String in TEAM:
		units.append(Progression.build_unit(id,{"level":35,"star":3,"gear":{}},{},TEAM))
	var floor_ok:=0
	var coin_sum:=0
	var treat_sum:=0
	var dogs:=[]
	var rules:=[]
	var base_campaign:=GameData.data().duplicate(true)
	ck(Ch.tower_stage(19,0,1).is_empty() and Ch.tower_stage(20,0,2).is_empty(),"locked before clear20 or skip")
	ck(Ch.tower_stage(20,0,0).is_empty() and Ch.tower_stage(20,30,31).is_empty(),"floor bounds")
	for floor_n: int in range(1,31):
		var config:=Ch.tower_stage(20,floor_ok,floor_n)
		ck(not config.is_empty(),"floor unlocked %d"%floor_n)
		if config.is_empty(): break
		var band:=floori((floor_n-1)/5.0)
		ck(config.rule==["rush","stakes","armor","hunt","dusk","sweep"][band] and config.id=="tower:%02d"%floor_n, "rule changes exactly every five floors")
		match band:
			0: ck(config.foes[0].speed==GameData.foe(config.foes[0].id).speed+18,"real rush")
			1: ck(config.goal=="hold","native stakes")
			2: ck(config.foes[0].shell and config.foes[2].shell,"real armor")
			3: ck(config.foes[0].pattern=="weak","weak targeting")
			4: ck(config.max_ticks==140,"native timer")
			5: ck(config.foes[0].pattern=="boss" and config.foes[1].pattern=="boss","double sweep")
		if not rules.has(config.rule): rules.append(config.rule)
		for f: Dictionary in config.foes:
			ck(not GameData.foe(f.id).is_empty() and GameData.dog(f.id).is_empty(),"native monster never canine")
		# Tầng 30 (hai trùm quét) không thắng bằng FORM: đội đổi sang xếp theo vai.
		var cells: Array[int] = FORM.duplicate()
		for template: int in Lib.FORMATIONS.size():
			if sim(config,units,cells).outcome=="won": break
			cells=Lib.cells_for(TEAM,template)
		var battle:=sim(config,units,cells)
		ck(battle!=null and battle.outcome=="won","obtainable five-dog lv35 star3 can clear %d"%floor_n)
		if battle==null or battle.outcome!="won": break
		var receipt:=Ch.tower_receipt(20,floor_ok,battle)
		ck(receipt.ok and receipt.first_clear and receipt.cleared==floor_n,"first clear")
		floor_ok=receipt.cleared
		coin_sum+=int(receipt.coins)
		treat_sum+=int(receipt.treats)
		if receipt.dog!="": dogs.append(receipt.dog)
		var replay:=sim(Ch.tower_stage(20,floor_ok,floor_n),units,cells)
		ck(replay.result()==battle.result(),"deterministic unlimited replay %d"%floor_n)
		var none:=Ch.tower_receipt(20,floor_ok,replay)
		ck(none.ok and not none.first_clear and none.cleared==floor_n and none.dog=="" and none.coins==0 and none.treats==0,"idempotent")
		ck(not Ch.tower_receipt(19,floor_ok,battle).ok,"require gate at settlement")
	ck(floor_ok==30 and rules.size()==6 and dogs==["tuyet"] and coin_sum==585 and treat_sum==6,"30 reachable floors, rescue exactly once")
	# A real weak dog loses; no reward, ticket or lost progress. Next attempt can win.
	var tiny: Array[Dictionary]=[units[0].duplicate(true)]
	tiny[0].hp=1;tiny[0].speed=1
	var defeat:=sim(Ch.tower_stage(20,0,1),tiny,[17])
	ck(defeat!=null and defeat.outcome=="lost","true loss")
	ck(not Ch.tower_receipt(20,0,defeat).ok and Ch.tower_receipt(20,0,defeat).coins==0,"loss pays nothing")
	var campaign:=Progression.stage_for_battle(1)
	campaign.foe_pm=1000
	ck(not Ch.tower_receipt(20,0,sim(campaign,units)).ok,"reject campaign result")
	ck(Ch.week_index(345599)==-1 and Ch.week_index(345600)==0 and Ch.week_index(950399)==0 and Ch.week_index(950400)==1,"Monday UTC cutover")
	ck(Ch.weekly_stage(29,1).is_empty() and Ch.weekly_stage(30,-1).is_empty(),"weekly gate")
	ck(Ch.weekly_squad(["fake"]).is_empty() and Ch.weekly_squad(["milo","milo"]).is_empty() and Ch.weekly_squad([]).is_empty() and Ch.weekly_squad(["milo","bap","vang","tuyet","xu","dau"]).is_empty(),"guest roster rejects invalids")
	for id: String in GameData.DOG_IDS:
		if id=="dom": ck(Ch.weekly_squad([id]).is_empty(),"late rescue not a free guest")
		var loan:=Ch.weekly_squad([id],id=="dom")
		ck(loan.size()==1 and loan[0]==Progression.build_unit(id,{"level":20,"star":1,"gear":{}},{},[id]),"any guest matches same naked lv20 build")
	var week0:=Ch.weekly_stage(30,0)
	var amplified:=sim(week0,units)
	ck(amplified.outcome=="won" and not Ch.weekly_receipt(30,-1,0,amplified).ok,"personal gear/levels cannot receive normalized reward")
	var under:=DogBattle.create(week0,FORM,Ch.weekly_squad(TEAM),100)
	under.run()
	ck(under.outcome=="won" and not Ch.weekly_receipt(30,-1,0,under).ok,"incorrect difficulty cannot receive weekly reward")
	# A first-turn boost may have been spent by settlement. Validate a frozen
	# starting loadout, not merely the surviving units' current HP or gauge.
	for field: String in ["start_shield","start_gauge","first_skill_pm","skill","art"]:
		var altered:=Ch.weekly_squad(TEAM)
		match field:
			"start_shield": altered[0].start_shield=80
			"start_gauge": altered[0].start_gauge=200
			"first_skill_pm": altered[0].first_skill_pm=1200
			"skill": altered[0].skill=altered[1].skill.duplicate(true)
			"art": altered[0].art=altered[1].art
		var boosted:=sim(week0,altered)
		ck(boosted.outcome=="won" and not Ch.weekly_receipt(30,-1,0,boosted).ok, "reject altered initial "+field)
	var stable:=Ch.weekly_squad(TEAM)
	var started:=DogBattle.create(week0,FORM,stable,week0.foe_pm)
	stable[0].skill.kind="none"
	started.run()
	ck(Ch.weekly_receipt(30,-1,0,started).first_clear, "UI edits after launch cannot alter the original loadout")
	var last:=-1
	var weekly_ids:=[]
	for w: int in 4:
		var stage:=Ch.weekly_stage(30,w)
		# Trùm thứ hai và thứ ba không thắng bằng FORM: đội mượn phải đổi một chỗ.
		var cells: Array[int] = FORM.duplicate()
		if w%3!=0: cells.assign([17,16,27,22,18])
		var b:=sim(stage,Ch.weekly_squad(TEAM),cells)
		ck(b!=null and b.outcome=="won","weekly boss reachable with normalized free dogs %d"%w)
		if b==null or b.outcome!="won": continue
		var receipt:=Ch.weekly_receipt(30,last,w,b)
		ck(receipt.first_clear and receipt.treats==2 and receipt.last_paid==w,"weekly reward")
		last=receipt.last_paid
		var second:=Ch.weekly_receipt(30,last,w,b)
		ck(second.ok and not second.first_clear and second.treats==0,"weekly replay no duplicate")
		ck(not Ch.weekly_receipt(30,w+1,w,b).ok and not Ch.weekly_receipt(30,last,w+1,b).ok,"rollback and stale fight blocked")
		ck(not Ch.weekly_receipt(29,-1,w,b).ok and not Ch.tower_receipt(30,0,b).ok,"no cross-mode credit")
		weekly_ids.append(stage.foes[0].id)
	ck(weekly_ids==["ho-ve","coc-tia","chuot-dau-dan","ho-ve"],"weekly rotation")
	ck(GameData.data()==base_campaign,"stage generation and sim never mutate campaign/roster data")
	print("%s Challenges: %d checks; %d/30 tower floors cleared and replayed, %d/4 weekly fights; rewards %d coins / %d tower treats / %s; failures %d" % ["PASS" if fails==0 else "FAIL",checks,floor_ok,weekly_ids.size(),coin_sum,treat_sum,str(dogs),fails])
	quit(0 if fails==0 else 1)
