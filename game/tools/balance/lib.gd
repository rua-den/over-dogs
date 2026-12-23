## Phần dùng chung của máy cân bằng. Chỉ gọi DogBattle, Progression, GameData, Player; không chép luật.
extends RefCounted

const HERE := "res://tools/balance/"

## Ô xếp từ con đứng trước nhất tới con đứng sau nhất. 0, 3, 4 dùng khi chỉnh; 1, 2, 5 để kiểm lại.
const FORMATIONS := [
	[16, 18, 17, 26, 28],
	[17, 16, 18, 22, 27],
	[15, 19, 17, 25, 29],
	[22, 16, 18, 25, 29],
	[15, 16, 21, 25, 20],
	[18, 19, 23, 29, 24],
]

## Sức mạnh chuẩn: đầu game L8 1 sao chiêu bậc 1; cuối game L45 4 sao chiêu bậc 4.
const PHASES := {
	"early": {"level": 8, "star": 1, "slot": 1, "tier": 0},
	"late": {"level": 45, "star": 4, "slot": 16, "tier": 3},
}
## Đồ trung tính cuối game: ba món ba bộ khác nhau nên không có thưởng bộ.
const NEUTRAL := {"collar": "red-collar", "vest": "field-vest", "band": "blue-band"}
## Sáu cách ráp: đủ bộ, hoặc 2 + 2 (vòng cổ, áo theo bộ đầu; khăn, giày theo bộ sau).
const BUILDS := {
	"canh4": ["canh", "canh"], "chay4": ["chay", "chay"], "san4": ["san", "san"],
	"canh2+chay2": ["canh", "chay"], "canh2+san2": ["canh", "san"], "chay2+san2": ["chay", "san"],
}


static func lineups() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(HERE + "lineups.json"))


static func team_list() -> Array:
	var ids: Array = GameData.DOG_IDS
	var out := []
	for a in 12:
		for b in range(a + 1, 12):
			for c in range(b + 1, 12):
				for d in range(c + 1, 12):
					for e in range(d + 1, 12):
						out.append([ids[a], ids[b], ids[c], ids[d], ids[e]])
	return out


static func stage_from(lineup: Dictionary) -> Dictionary:
	var foes: Array[Dictionary] = []
	for placed: Dictionary in lineup.foes:
		var foe := GameData.foe(placed.foe)
		var entry := {"shell": foe.get("shell", false), "cell": int(placed.cell)}
		for key: String in ["id", "name", "art", "tag", "hp", "power", "speed", "range", "pattern"]:
			entry[key] = foe[key]
		foes.append(entry)
	return {"id": lineup.name, "goal": lineup.goal, "foes": foes}


static func front_rank(id: String) -> int:
	var dog := GameData.dog(id)
	match dog.role:
		"do":
			return 0
		"can":
			return 1 if dog.range == 1 else 3
		"ho":
			return 2 if dog.range == 1 else 4
	return 5


## Ô của từng con theo đúng thứ tự trong đội: con đứng trước nhận ô đầu mẫu.
static func cells_for(team: Array, template: int) -> Array[int]:
	var order := range(team.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var ra := front_rank(team[a])
		var rb := front_rank(team[b])
		return a < b if ra == rb else ra < rb)
	var cells: Array[int] = []
	cells.resize(team.size())
	for i in order.size():
		cells[order[i]] = FORMATIONS[template][i]
	return cells


static func item_of(set_id: String, slot: String) -> String:
	for item: Dictionary in GameData.gear().items:
		if item.set == set_id and item.slot == slot:
			return item.id
	return ""


static func gear_for(build: String, tier: int) -> Dictionary:
	var gear := {}
	if tier == 0:
		return gear
	if build == "":
		for slot: String in NEUTRAL:
			gear[slot] = {"item": NEUTRAL[slot], "tier": tier}
		return gear
	var sets: Array = BUILDS[build]
	for i in 4:
		var slot: String = GameData.SLOTS[i]
		gear[slot] = {"item": item_of(sets[i / 2], slot), "tier": tier}
	return gear


static func squad(team: Array, phase: String, focal: String = "", build: String = "") -> Array[Dictionary]:
	var p: Dictionary = PHASES[phase]
	var slots := {}
	for slot: String in GameData.SLOTS:
		slots[slot] = p.slot
	var out: Array[Dictionary] = []
	for id: String in team:
		var gear := gear_for(build if id == focal else "", p.tier)
		out.append(Progression.build_unit(id, {"level": p.level, "star": p.star, "gear": gear}, slots, team))
	return out


static func fight(stage: Dictionary, cells: Array[int], units: Array[Dictionary], foe_pm: int) -> DogBattle:
	var battle := DogBattle.create(stage, cells, units, foe_pm)
	battle.record_events = false
	battle.run()
	return battle


## Vá dữ liệu trong bộ nhớ để thử một thay đổi: {"dogs.xoay.hp": 150, "dogs.vang.skill.reach": 3,
## "economy.synergy.2.pm": 60}.
static var _base: Dictionary = {}


static func patch(changes: Dictionary) -> void:
	var data := GameData.data()
	if _base.is_empty():
		_base = {"dogs": data.dogs.duplicate(true), "economy": data.economy.duplicate(true)}
	for file: String in _base:
		data[file] = _base[file].duplicate(true)
	for path: String in changes:
		var parts := path.split(".")
		var target: Variant = GameData.dog(parts[1]) if parts[0] == "dogs" else data[parts[0]]
		for i in range(2 if parts[0] == "dogs" else 1, parts.size() - 1):
			target = target[int(parts[i])] if target is Array else target[parts[i]]
		var value: Variant = changes[path]
		target[parts[parts.size() - 1]] = int(value) if value is float else value
