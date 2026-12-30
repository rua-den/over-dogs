class_name Challenges
extends RefCounted
## Side encounters have namespaced IDs and receipts. They never call claim_stage()
## or mutate a player/save; persist grants and the receipt watermark atomically.
## Bosses/enemy art are the existing, rights-tracked native encounters.
const FLOORS := 30
const TOWER_GATE := 20
const WEEKLY_GATE := 30
const WEEKLY_LEVEL := 20
## Đội mặc định thắng được khoảng 30-55% trong 792 đội mượn; xếp lại thì thêm.
const WEEKLY_PM := [3650, 3250, 3800]
## Tầng càng cao quái càng mạnh: đội vừa qua màn 20 dừng quanh tầng 15.
const TOWER_PM_BASE := 2200
const TOWER_PM_STEP := 90
const CELLS := [11,13,7,1,3]
const BAND := [
	{"rule":"rush","tip":"Chuột chạy nhanh. Chặn đường vào hàng sau.","foes":["chuot","chuot-lau","bo","qua"]},
	{"rule":"stakes","tip":"Giữ ít nhất hai cọc đèn đủ 20 giây.","foes":["bo","coc","chuot","qua-den"]},
	{"rule":"armor","tip":"Mọi quái đều có vỏ: mang cún tung chiêu nhanh.","foes":["bo","cua-gom","chuot","coc"]},
	{"rule":"hunt","tip":"Quái nhắm cún yếu. Bọc lót cho hàng sau.","foes":["qua","chuot-lau","lua","qua-den"]},
	{"rule":"dusk","tip":"Đèn tắt sau 42 giây: kết thúc trận trước đó.","foes":["chuot-dau-dan","coc","lua","bo"]},
	{"rule":"sweep","tip":"Hai trùm quét theo hàng. Đừng đứng túm lại.","foes":["ho-ve","coc-tia","chuot","qua-den"]},
]
const WEEK_BOSSES := ["ho-ve","coc-tia","chuot-dau-dan"]
const WEEK_ESCORTS := [["bo","qua","chuot-lau"],["coc","lua","qua-den"],["chuot-lau","bo","chuot"]]

static func _unit(id: String, cell: int) -> Dictionary:
	var out := GameData.foe(id).duplicate(true)
	out.cell=cell
	return out

## Next floor OR any already cleared floor. An invalid request cannot consume a try.
static func tower_stage(claimed: int, cleared: int, floor_n: int) -> Dictionary:
	if claimed < TOWER_GATE or cleared < 0 or cleared > FLOORS or floor_n < 1 or floor_n > mini(FLOORS, cleared+1):
		return {}
	@warning_ignore("integer_division")
	var band: Dictionary=BAND[(floor_n-1)/5]
	var foes: Array[Dictionary]=[]
	for index: int in band.foes.size():
		var cell: int=CELLS[index]
		if floor_n%2==0: # alternate sides, preserve rows and avoid collisions
			cell += 4-2*(cell%5)
		var u:=_unit(band.foes[index],cell)
		match band.rule:
			"rush": u.speed+=18
			"armor": u.shell=true
			"hunt": u.pattern="weak"
		foes.append(u)
	if floor_n%5==0:
		foes.append(_unit("qua-den",CELLS[4] if floor_n%2==1 else 1))
	return {"id":"tower:%02d"%floor_n, "mode":"tower","floor":floor_n,"name":"Tháp đèn · Tầng %d"%floor_n,
		"rule":band.rule,"tip":band.tip,"goal":"hold" if band.rule=="stakes" else "eliminate",
		"max_ticks":140 if band.rule=="dusk" else DogBattle.MAX_TICKS,
		"foes":foes,"foe_pm":TOWER_PM_BASE+TOWER_PM_STEP*floor_n}

## The caller must pass the currently saved watermark, not an old view model. On
## replay or a loss, grant nothing (no limit on attempts). Reward values are early
## tuning, not a Gate-A result. The final dog's grant is coupled to floor advancement.
static func tower_receipt(claimed: int, cleared: int, battle: DogBattle) -> Dictionary:
	var none := {"ok":false,"first_clear":false,"cleared":cleared,"dog":"","coins":0,"treats":0}
	if battle==null or battle.outcome!="won" or battle.stage.get("mode")!="tower":
		return none
	var n: int=battle.stage.get("floor",0)
	var expected:=tower_stage(claimed,cleared,n)
	if not _matches_encounter(battle,expected):
		return none
	none.ok=true
	if n<=cleared:
		return none
	return {"ok":true,"first_clear":true,"cleared":n,"dog":"tuyet" if n==FLOORS else "",
		"coins":4+n, "treats":1 if n%5==0 else 0}

## A week index is monotonic from a single agreed Monday (1970-01-05 UTC).
## The caller supplies the current Unix timestamp; no simulator polled wall clock.
static func week_index(unix_seconds: int) -> int:
	if unix_seconds<345600:
		return -1
	@warning_ignore("integer_division")
	return (unix_seconds-345600)/604800

static func weekly_stage(claimed: int, week: int) -> Dictionary:
	if claimed<WEEKLY_GATE or week<0: return {}
	var slot:=week%WEEK_BOSSES.size()
	var lead:=_unit(WEEK_BOSSES[slot],7)
	lead.hp*=2
	var foes: Array[Dictionary]=[lead]
	var positions:=[11,13,2]
	for i: int in 3:
		foes.append(_unit(WEEK_ESCORTS[slot][i],positions[i]))
	return {"id":"weekly:%d"%week,"week":week,"mode":"weekly","name":"Trùm tuần · "+str(lead.name),
		"goal":"eliminate","tip":"Tất cả cún ở cấp 20, một sao, không trang bị. Có thể mượn cún.",
		"foes":foes,"foe_pm":WEEKLY_PM[slot]}

## Every roster member (even if unowned) is selectable on exactly the same build.
## Breed, skill and team synergy remain distinct; ignore all personal progression and meals.
static func weekly_squad(ids: Array, allow_dom: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	if ids.is_empty() or ids.size()>DogBattle.MAX_TEAM: return out
	var used:={}
	for id: Variant in ids:
		if not id is String or not GameData.DOG_IDS.has(id) or used.has(id): return []
		if id == "dom" and not allow_dom: return []
		used[id]=true
	for id: String in ids:
		out.append(Progression.build_unit(id,{"level":WEEKLY_LEVEL,"star":1,"gear":{}},{},ids))
	return out

## Ask again with the returned week watermark: replays give nothing. Clock rollback,
## an old fight after rollover, a future claim, or a campaign fight cannot pay.
static func weekly_receipt(claimed: int, last_paid: int, week: int, battle: DogBattle, allow_dom: bool = false) -> Dictionary:
	var none:={"ok":false,"first_clear":false,"last_paid":last_paid,"coins":0,"treats":0}
	if battle==null or battle.outcome!="won" or last_paid< -1 or week<last_paid: return none
	var expected:=weekly_stage(claimed,week)
	if not _matches_encounter(battle,expected) or not _normalized(battle,allow_dom): return none
	none.ok=true
	if week==last_paid: return none
	return {"ok":true,"first_clear":true,"last_paid":week,"coins":0,"treats":2}

## Fight screens pass stage and foe_pm separately. Reject an accidental campaign
## multiplier even when the metadata dictionary is intact (an offline rule guard).
static func _matches_encounter(battle: DogBattle, expected: Dictionary) -> bool:
	if expected.is_empty() or battle.stage!=expected: return false
	var index:=0
	for u: DogUnit in battle.units:
		if not u.is_foe: continue
		if index>=expected.foes.size(): return false
		var src: Dictionary=expected.foes[index]
		if u.roster_id!=src.id or u.max_hp!=maxi(1,Fx.mul(src.hp,expected.foe_pm)) or u.power_m!=maxi(1,Fx.mul(src.power*Fx.ONE,expected.foe_pm)): return false
		index+=1
	return index==expected.foes.size()

## Same requested week, but built with the player's personal stats/gear? Don't pay.
static func _normalized(battle: DogBattle, allow_dom: bool) -> bool:
	var ids: Array=[]
	for u: DogUnit in battle.units:
		if not u.is_foe: ids.append(u.roster_id)
	var expected:=weekly_squad(ids,allow_dom)
	return not expected.is_empty() and battle.started_with_squad(expected)
