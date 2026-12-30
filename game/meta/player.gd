class_name Player
extends RefCounted
## Chỗ duy nhất đổi tài nguyên. Làm việc trực tiếp trên state.player của bản lưu.
## Mỗi hành động trả {ok, reason}; thất bại thì không đổi gì.

const Challenges := preload("res://meta/challenges.gd")
const Expedition := preload("res://meta/expedition.gd")
const Daily := preload("res://meta/daily_quests.gd")
const ShopExchange := preload("res://meta/exchange.gd")
## Kết thúc hành trình Xóm nhỏ cũ; cũng là giới hạn bản lưu v4.
const CORE_STAGE_COUNT := 60
const SPACE_STAGE_COUNT := 78
const EXPEDITION_GATE := 90
const EXPEDITION_EPILOGUE := "epilogue:bua-com-chung"
const TEAM_SIZE := 5
const CAP := 1_000_000_000
const DAY_HISTORY := 60
const NAME_LIMIT := 12
const MEAL_FIGHTS := 5
## Mây về đàn ở ngày chơi thứ 7, và được cho mượn ở trùm nhỏ đầu tiên.
const MAY_ID := "may"
const MAY_DAY := 7
const MAY_LOAN_STAGE := 5
## Miễn phí, mỗi lúc một món.
const MEALS := {
	"chao": {"name": "Cháo", "text": "Vào trận có khiên 8% máu."},
	"comnam": {"name": "Cơm nắm", "text": "Vào trận đầy sẵn 20% thanh."},
	"xuong": {"name": "Xương hầm", "text": "Chiêu đầu mạnh thêm 20%."},
}
## Màn của bản cũ, theo thứ tự, ứng với màn 1..5 mới.
const LEGACY_STAGES: Array[String] = ["ngo-tre", "san-phoi-giu-co", "bo-muong", "ben-nuoc", "dau-lang"]
const REASONS := {
	"unknown": "Không có mục này.",
	"not_owned": "Cún này chưa về đàn.",
	"max": "Đã tới mức cao nhất.",
	"rice": "Chưa đủ cơm.",
	"shards": "Chưa đủ mảnh.",
	"stone": "Chưa đủ đá rèn.",
	"no_item": "Trong túi không có món này.",
	"same": "Đang mặc món này rồi.",
	"team": "Đội hình chưa hợp lệ.",
	"claimed": "Phần thưởng này đã nhận.",
	"order": "Cần qua màn trước.",
	"epilogue_pending": "Đọc đoạn kết màn 60 để mở Đồng nước.",
	"not_cleared": "Chưa qua màn này.",
	"cap": "Hôm nay đã hết lượt nhận thưởng.",
	"clock": "Giờ máy không hợp lệ.",
	"quest_pending": "Chơi hết một trận ở bản đồ thường trước nhé.",
	"coins": "Chưa đủ xu.",
	"treats": "Chưa có bánh thưởng.",
	"locked": "Cần qua màn 2.",
	"quote_stale": "Số dư đã đổi. Hãy chọn lại.",
}

## Người chơi vừa làm một việc (chỉ mã và số), cho nhật ký chơi thử.
signal acted(kind: String, detail: Dictionary)

var state: Dictionary
## Trả ngày theo máy, dạng "YYYY-MM-DD".
var _today: Callable


func _init(player_state: Dictionary, today: Callable = Callable()) -> void:
	state = player_state
	_today = today


const STARTERS := ["vang", "bap", "milo"]


func starter_id() -> String:
	return state.get("starter", "vang")


func adopt(id: String) -> void:
	if id not in STARTERS or state.name != "" or state.claimed != 0 or state.dogs.size() != 1:
		return
	state.starter = id
	state.focus = id
	state.team = [id]
	state.dogs = {id: _new_dog(1)}


func arrival_id(id: String) -> String:
	return "vang" if id == starter_id() else id


static func default_state() -> Dictionary:
	var dog: String = GameData.economy().start_dog
	return {
		"rice": 0,
		"stone": 0,
		"shards": {},
		"focus": dog,
		"starter": dog,
		"dogs": {dog: _new_dog(1)},
		"team": [dog],
		"slots": {"collar": 1, "vest": 1, "band": 1, "paws": 1},
		"bag": {},
		"claimed": 0,
		"tower_cleared": 0,
		"coins": 0,
		"treats": 0,
		"weekly_last_paid": -1,
		"day": "",
		"days": [],
		"name": "",
		"sound": true,
		"meal": {"id": "", "left": 0},
		"seen": [],
		"imported": false,
		"played": 0,
		"last_played": "",
	}


static func _new_dog(level: int) -> Dictionary:
	return {"level": level, "star": 1, "gear": {}}


## Đưa dữ liệu đọc từ tệp về đúng dạng; mục sai bị bỏ.
static func sanitize(raw: Dictionary) -> Dictionary:
	var out := default_state()
	var growth: Dictionary = GameData.economy().growth
	for key: String in ["rice", "stone"]:
		out[key] = _int(raw.get(key), 0, CAP, 0)
	out.claimed = _int(raw.get("claimed"), 0, GameData.stage_count(), 0)
	# Tháp không thể mở trước màn 20; tiền và bánh không dùng làm phần thưởng chiến dịch.
	if out.claimed >= Challenges.TOWER_GATE:
		out.tower_cleared = _int(raw.get("tower_cleared"), 0, Challenges.FLOORS, 0)
		out.treats = _int(raw.get("treats"), 0, CAP, 0)
	if out.claimed >= 2: # Từ v4 nhiệm vụ ngày cũng cho xu, trước khi mở Tháp.
		out.coins = _int(raw.get("coins"), 0, CAP, 0)
	# Dành chỗ cho mốc trùm tuần trong v3, kể cả khi màn đó chưa có đường vào.
	var week: Variant = raw.get("weekly_last_paid")
	if out.claimed >= Challenges.WEEKLY_GATE and (week is int or week is float) \
			and is_finite(week) and float(week) == floorf(float(week)) and week >= -1 and week <= CAP:
		out.weekly_last_paid = int(week)
	var shards := _dict(raw.get("shards"))
	var dogs := _dict(raw.get("dogs"))
	# Current high-water alone cannot create a recruit. Only the real M82 claim writes
	# this marker and actual owned record together (normal atomic dual-save).
	var claim: Variant = raw.get("claimed")
	var rescued: bool = (claim is int or claim is float) and is_finite(claim) and float(claim)==floorf(float(claim)) and claim>=82 and claim<=GameData.stage_count() and raw.get("dom_rescue") is bool and raw.dom_rescue and dogs.get("dom") is Dictionary and raw.get("seen") is Array and "epilogue:trai-dat-an-toan" in raw.seen
	if rescued: out.dom_rescue = true
	var first: Variant = raw.get("starter")
	if first in STARTERS and dogs.get(first) is Dictionary:
		out.starter = first
		out.focus = first
		out.dogs.clear()
	for id: String in GameData.DOG_IDS:
		if id == "dom" and not rescued: continue
		var count := _int(shards.get(id), 0, CAP, 0)
		if count > 0:
			out.shards[id] = count
		if not dogs.get(id) is Dictionary:
			continue
		var dog := _new_dog(_int(dogs[id].get("level"), 1, growth.max_level, 1))
		dog.star = _int(dogs[id].get("star"), 1, growth.max_star, 1)
		var gear := _dict(dogs[id].get("gear"))
		for slot: String in GameData.SLOTS:
			var worn := _dict(gear.get(slot))
			var item: Variant = worn.get("item")
			var tier := _int(worn.get("tier"), 1, 3, 0)
			if item is String and tier > 0 and GameData.item(item).get("slot") == slot:
				dog.gear[slot] = {"item": item, "tier": tier}
		out.dogs[id] = dog
	var focus: Variant = raw.get("focus")
	if focus is String and out.dogs.has(focus):
		out.focus = focus
	var team := []
	if raw.get("team") is Array:
		for id: Variant in raw.team:
			if id is String and out.dogs.has(id) and not team.has(id) and team.size() < TEAM_SIZE:
				team.append(id)
	for id: String in out.dogs:
		if team.size() < mini(TEAM_SIZE, out.dogs.size()) and not team.has(id):
			team.append(id)
	out.team = team
	var slots := _dict(raw.get("slots"))
	for slot: String in GameData.SLOTS:
		out.slots[slot] = _int(slots.get(slot), 1, growth.max_slot, 1)
	var bag := _dict(raw.get("bag"))
	for key: Variant in bag:
		var parts := String(key).split(":")
		var count := _int(bag[key], 0, CAP, 0)
		if count > 0 and parts.size() == 2 and not GameData.item(parts[0]).is_empty() \
				and parts[1] in ["1", "2", "3"]:
			out.bag[String(key)] = count
	if _is_day(raw.get("day")):
		out.day = raw.day
	if raw.get("days") is Array:
		for entry: Variant in raw.days:
			if entry is Dictionary and _is_day(entry.get("day")):
				var record := {"day": entry.day, "daily": entry.get("daily") == true,
						"replays": _int(entry.get("replays"), 0, CAP, 0)}
				if entry.has("quest_split"):
					var q: Variant = entry.quest_split
					if q is Dictionary and Daily._valid(q) and q.day == entry.day:
						record.quest_split = {"day": entry.day, "basis": int(q.basis),
								"split": q.split, "chest": q.chest, "quest": q.quest, "finished": q.finished}
					else:
						record.daily = true # Malformed v4 receipt must not reopen a paid chest.
				out.days.append(record)
		out.days = out.days.slice(maxi(0, out.days.size() - DAY_HISTORY))
	if raw.get("name") is String:
		out.name = String(raw.name).strip_edges().left(NAME_LIMIT)
	out.sound = raw.get("sound") != false
	var meal := _dict(raw.get("meal"))
	var left := _int(meal.get("left"), 0, MEAL_FIGHTS, 0)
	var meal_id: Variant = meal.get("id")
	if left > 0 and meal_id is String and MEALS.has(meal_id):
		out.meal = {"id": meal_id, "left": left}
	if raw.get("seen") is Array:
		for flag: Variant in raw.seen:
			if flag is String and flag == "story:dom" and not rescued: continue
			if flag is String and not out.seen.has(flag) and out.seen.size() < 100:
				out.seen.append(flag)
	out.imported = raw.get("imported") == true
	if raw.has("played"):
		out.played = _int(raw.played, 0, CAP, 0)
		if _is_day(raw.get("last_played")):
			out.last_played = raw.last_played
	else:
		# Bản lưu trước khi có bộ đếm: lấy các ngày đã nhớ.
		for entry: Dictionary in out.days:
			out.played += 1
			out.last_played = maxi_day(out.last_played, entry.day)
	# No default field for old saves. Only an unlocked, exact v1 ledger can
	# acquire this optional key; SaveStore rejects corrupt v6 payloads before
	# sanitizing to ensure a paid watermark can never silently reset.
	if expedition_saved_valid(raw) and _expedition_gate(out):
		out.expedition = {"seed": Expedition.SEED, "rules_version": Expedition.RULE_VERSION, "cleared": int(raw.expedition.cleared)}
	return out


static func maxi_day(a: String, b: String) -> String:
	return b if b > a else a


static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _int(value: Variant, low: int, high: int, fallback: int) -> int:
	if not (value is int or value is float) or not is_finite(value):
		return fallback
	return int(clampf(float(value), low, high))


static func _is_day(value: Variant) -> bool:
	return value is String and value.length() == 10 and Time.get_unix_time_from_datetime_string(value) > 0


# --- Tên, món ăn ---

## Tên hiện trong game; chỉ con cún đầu đàn đặt được tên, lưu trên máy.
func dog_name(dog_id: String) -> String:
	if dog_id == starter_id() and state.name != "":
		return state.name
	return GameData.dog(dog_id).name


func set_dog_name(text: String) -> void:
	state.name = text.strip_edges().left(NAME_LIMIT)


func choose_meal(id: String) -> Dictionary:
	if not MEALS.has(id):
		return _no("unknown")
	state.meal = {"id": id, "left": MEAL_FIGHTS}
	acted.emit("meal", {"meal": id})
	return _yes()


## Gọi một lần sau mỗi trận, thắng hay thua.
func meal_fought() -> void:
	if state.meal.left > 0:
		state.meal.left -= 1
		if state.meal.left == 0:
			state.meal.id = ""


func _apply_meal(unit: Dictionary) -> void:
	if state.meal.left <= 0:
		return
	match state.meal.id:
		"chao":
			unit.start_shield = Progression._mul(unit.hp, 80)
		"comnam":
			unit.start_gauge = mini(1000, int(unit.start_gauge) + 200)
		"xuong":
			unit.first_skill_pm = 1200


# --- Cún, đồ, đội ---

## Cấp cao nhất có thể lên ngay với số cơm đang có (bằng cấp hiện tại nếu chưa đủ).
func max_affordable_level(dog_id: String) -> int:
	if not state.dogs.has(dog_id):
		return 0
	var level: int = state.dogs[dog_id].level
	var rice: int = state.rice
	while level < GameData.economy().growth.max_level and rice >= Progression.level_cost(level):
		rice -= Progression.level_cost(level)
		level += 1
	return level


## target = 0 nghĩa là lên một cấp. Lên đủ tới target hoặc không lên gì.
func level_up(dog_id: String, target: int = 0) -> Dictionary:
	if not state.dogs.has(dog_id):
		return _no("not_owned")
	var level: int = state.dogs[dog_id].level
	var goal := level + 1 if target == 0 else target
	if goal <= level or goal > GameData.economy().growth.max_level:
		return _no("max")
	if goal > max_affordable_level(dog_id):
		return _no("rice")
	for step: int in range(level, goal):
		state.rice -= Progression.level_cost(step)
	state.dogs[dog_id].level = goal
	_catch_up()
	acted.emit("level_up", {"dog": dog_id, "level": goal})
	return _yes()


func star_up(dog_id: String) -> Dictionary:
	if not state.dogs.has(dog_id):
		return _no("not_owned")
	var star: int = state.dogs[dog_id].star
	if star >= GameData.economy().growth.max_star:
		return _no("max")
	var cost := Progression.star_cost(star)
	var have: int = state.shards.get(dog_id, 0)
	if have < cost:
		return _no("shards")
	if have == cost:
		state.shards.erase(dog_id)
	else:
		state.shards[dog_id] = have - cost
	state.dogs[dog_id].star = star + 1
	acted.emit("star_up", {"dog": dog_id, "star": star + 1})
	return _yes()


## Nâng một trong 4 rãnh chung của cả đội.
func slot_up(slot: String) -> Dictionary:
	if not state.slots.has(slot):
		return _no("unknown")
	var level: int = state.slots[slot]
	if level >= GameData.economy().growth.max_slot:
		return _no("max")
	var cost := Progression.slot_cost(level)
	if state.stone < cost:
		return _no("stone")
	state.stone -= cost
	state.slots[slot] = level + 1
	acted.emit("slot_up", {"slot": slot, "level": level + 1})
	return _yes()


## item = "" để cởi. Món cũ về túi, đổi qua lại không mất gì.
func equip(dog_id: String, slot: String, item: String, tier: int = 0) -> Dictionary:
	if not state.dogs.has(dog_id):
		return _no("not_owned")
	if not slot in GameData.SLOTS or (item != "" and GameData.item(item).get("slot") != slot):
		return _no("unknown")
	var gear: Dictionary = state.dogs[dog_id].gear
	var key := "%s:%d" % [item, tier]
	var worn: Dictionary = gear.get(slot, {})
	if item == "" and worn.is_empty() or not worn.is_empty() and "%s:%d" % [worn.item, worn.tier] == key:
		return _no("same")
	if item != "" and int(state.bag.get(key, 0)) < 1:
		return _no("no_item")
	if not worn.is_empty():
		_give_item(worn.item, worn.tier)
	if item == "":
		gear.erase(slot)
	else:
		state.bag[key] -= 1
		if state.bag[key] == 0:
			state.bag.erase(key)
		gear[slot] = {"item": item, "tier": tier}
	acted.emit("gear", {"dog": dog_id, "slot": slot, "item": item if item != "" else "none", "tier": tier})
	return _yes()


## Đúng min(5, số cún đang có) cún khác nhau. Thứ tự ứng với ô đội hình.
func valid_team(ids: Array) -> bool:
	if ids.size() != mini(TEAM_SIZE, state.dogs.size()):
		return false
	var seen := {}
	for id: Variant in ids:
		if not id is String or not state.dogs.has(id) or seen.has(id):
			return false
		seen[id] = true
	return true


func set_team(ids: Array) -> Dictionary:
	if not valid_team(ids):
		return _no("team")
	state.team = ids.duplicate()
	_catch_up()
	acted.emit("team", {"team": state.team})
	return _yes()


## Con được nhận mảnh.
func set_focus(dog_id: String) -> Dictionary:
	if not state.dogs.has(dog_id):
		return _no("not_owned")
	state.focus = dog_id
	return _yes()


## Đội ra trận ở màn n: đội của mình, thiếu thì mượn cún khách cho đủ 5.
func team_for_stage(n: int) -> Array:
	var team: Array = state.team.duplicate()
	if state.dogs.size() >= TEAM_SIZE or n > GameData.stage_count() or n > SPACE_STAGE_COUNT:
		return team
	# Dành ô cuối cho Mây nếu còn thiếu. Không bao giờ thay cún đã chọn.
	var may_guest := lends_may(n)
	var limit := TEAM_SIZE - int(may_guest)
	for guest: String in GameData.economy().guests:
		var id := arrival_id(guest)
		if team.size() < limit and not state.dogs.has(id) and not team.has(id):
			team.append(id)
	if may_guest:
		team.append(MAY_ID)
	return team


func lends_may(n: int) -> bool:
	return n == MAY_LOAN_STAGE and state.claimed < n and state.dogs.size() < TEAM_SIZE and not state.dogs.has(MAY_ID)


## Cún mới về mà chuyện cứu chưa được xem.
func unseen_stories() -> Array[String]:
	var out: Array[String] = []
	for id: String in state.dogs:
		if id != starter_id() and not state.seen.has("story:" + id):
			out.append(id)
	return out


## Chuyện kết chỉ hiện nếu màn thật có metadata và đã qua lần đầu.
## Mốc claimed/seen đã nằm trong bản lưu; không có thưởng hoặc stage ID ngoài dữ liệu.
func unseen_epilogues() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for stage: Dictionary in GameData.data().campaign.stages:
		if int(stage.id) > state.claimed:
			break
		var meta: Variant = stage.get("first_clear_epilogue")
		if not meta is Dictionary or not meta.get("id") is String or not meta.get("text") is String:
			continue
		if meta.id.is_empty() or meta.text.is_empty() or state.seen.has("epilogue:" + meta.id):
			continue
		out.append({"id": meta.id, "text": meta.text, "stage": stage.id})
	return out


## Ghi nhận kết thúc chặng cũ trước khi mở bất kỳ nội dung sau màn 60.
func frontier_story_pending() -> bool:
	var frontier := int(state.claimed)
	if frontier not in [CORE_STAGE_COUNT, SPACE_STAGE_COUNT, 86, 90] or GameData.stage_count() <= frontier:
		return false
	var meta: Dictionary = GameData.stage(frontier).get("first_clear_epilogue", {})
	var id := str(meta.get("id", ""))
	return id.is_empty() or not state.seen.has("epilogue:" + id)


func frontier_reason() -> String:
	if int(state.claimed)==90: return "Đọc đoạn kết Bữa cơm chung để mở lối xóm tùy chọn."
	if int(state.claimed)==86: return "Đọc đoạn kết Vườn đèn để mở Bữa cơm chung."
	return "Đọc đoạn kết Tổ mẹ để mở Bưu trạm đường về." if int(state.claimed) == SPACE_STAGE_COUNT else REASONS.epilogue_pending


func max_open_stage() -> int:
	var next := mini(int(state.claimed) + 1, GameData.stage_count())
	return int(state.claimed) if frontier_story_pending() else next


func see(flag: String) -> void:
	if not state.seen.has(flag):
		state.seen.append(flag)


## Cún cho DogBattle, cùng thứ tự với team_for_stage.
func squad_for_stage(n: int) -> Array[Dictionary]:
	var team := team_for_stage(n)
	var squad: Array[Dictionary] = []
	for id: String in team:
		var build: Dictionary = state.dogs[id] if state.dogs.has(id) else _new_dog(_join_level())
		var unit := Progression.build_unit(id, build, state.slots, team)
		unit.name = dog_name(id)
		unit.loaned = not state.dogs.has(id)
		_apply_meal(unit)
		squad.append(unit)
	return squad


## Tháp dùng đội sở hữu và sức mạnh hiện tại, không mượn cún theo chiến dịch,
## không kích hoạt hoặc tiêu hao món ăn dành cho tuyến chính.
func tower_squad() -> Array[Dictionary]:
	var team: Array = state.team.duplicate()
	var squad: Array[Dictionary] = []
	for id: String in team:
		var unit := Progression.build_unit(id, state.dogs[id], state.slots, team)
		unit.name = dog_name(id)
		squad.append(unit)
	return squad


## Exact optional mode ledger. v1-v5 saves have no ledger, which is distinct
## from an invalid v6 ledger. Never clamp an unknown or paid watermark to zero.
static func _expedition_int(v: Variant, low: int, high: int) -> bool:
	return (v is int or v is float) and is_finite(v) and float(v) == floorf(float(v)) and v >= low and v <= high


static func _expedition_gate(raw: Dictionary) -> bool:
	return _expedition_int(raw.get("claimed"), EXPEDITION_GATE, GameData.stage_count()) and raw.get("seen") is Array and EXPEDITION_EPILOGUE in raw.seen


static func expedition_saved_valid(raw: Dictionary) -> bool:
	if not _expedition_gate(raw) or not raw.get("expedition") is Dictionary:
		return false
	var progress: Dictionary = raw.expedition
	return progress.size() == 3 and progress.has_all(["seed", "rules_version", "cleared"]) \
		and _expedition_int(progress.seed, Expedition.SEED, Expedition.SEED) \
		and _expedition_int(progress.rules_version, Expedition.RULE_VERSION, Expedition.RULE_VERSION) \
		and _expedition_int(progress.cleared, 1, Expedition.MAX_WAVE)


func expedition_available() -> bool:
	return _expedition_gate(state) and (not state.has("expedition") or expedition_saved_valid(state))


## Copy, not a mutable handle to saved progress. Malformed live state fails
## closed instead of opening Wave 1 again.
func expedition_progress() -> Dictionary:
	if not state.has("expedition"):
		return {"seed": Expedition.SEED, "rules_version": Expedition.RULE_VERSION, "cleared": 0}
	return state.expedition.duplicate(true) if expedition_saved_valid(state) else {}


func expedition_stage() -> Dictionary:
	if not expedition_available():
		return {}
	var progress := expedition_progress()
	if int(progress.cleared) >= Expedition.MAX_WAVE:
		return {}
	return Expedition.stage(int(progress.seed), int(progress.cleared) + 1)


## The currently saved owned team and actual builds, never a guest, meal or
## normalized Weekly roster. Existing encounter-local formation is separate.
func expedition_squad() -> Array[Dictionary]:
	if not expedition_available() or not state.get("team") is Array or not valid_team(state.team) or state.team.is_empty():
		return []
	return tower_squad()


## The next canonical wave is the only reward authority. No replay receipt,
## daily/tower/weekly mutations, meal consumption, or campaign advancement.
## Main commits this single in-memory transaction via SaveStore before showing
## success or allowing another wave; on a failed write it keeps pending state.
func claim_expedition(battle: DogBattle) -> Dictionary:
	var progress := expedition_progress()
	var none := {"ok": false, "first_clear": false, "cleared": int(progress.get("cleared", 0)),
		"wave": int(progress.get("cleared", 0)) + 1, "rice": 0, "stone": 0, "reward": {}, "reason": "not_cleared"}
	var expected := expedition_stage()
	var squad := expedition_squad()
	if expected.is_empty() or squad.is_empty() or battle == null or not battle.expedition_receipt_matches(expected, squad):
		return none
	var wave := int(expected.wave)
	var grant := Expedition.reward(wave)
	var before_rice: int = state.rice
	var before_stone: int = state.stone
	# All validation above. Commit both wallet changes and one high-watermark
	# together; the canonical next-wave ID now rejects this battle forever.
	_add("rice", int(grant.rice))
	_add("stone", int(grant.stone))
	state.expedition = {"seed": Expedition.SEED, "rules_version": Expedition.RULE_VERSION, "cleared": wave}
	var actual_rice: int = state.rice - before_rice
	var actual_stone: int = state.stone - before_stone
	return {"ok": true, "first_clear": true, "cleared": wave, "wave": wave, "rice": actual_rice,
		"stone": actual_stone, "reward": {"rice": actual_rice, "stone": actual_stone}, "reason": ""}


## Chỉ nhận biên nhận từ trận Tháp thật, dùng mốc hiện tại nên không cộng trùng.
func claim_tower(battle: DogBattle) -> Dictionary:
	var receipt := Challenges.tower_receipt(state.claimed, state.tower_cleared, battle)
	if not receipt.ok or not receipt.first_clear:
		return receipt
	state.tower_cleared = receipt.cleared
	for key: String in ["coins", "treats"]:
		var previous: int = state[key]
		_add(key, int(receipt[key]))
		receipt[key] = int(state[key]) - previous
	var id: String = receipt.dog
	if id != "" and not state.dogs.has(id):
		state.dogs[id] = _new_dog(_join_level())
		if state.team.size() < TEAM_SIZE:
			state.team.append(id)
	else:
		receipt.dog = ""
	acted.emit("tower_reward", {"floor": state.tower_cleared, "coins": receipt.coins, "treats": receipt.treats, "dog": receipt.dog})
	return receipt


## Trùm tuần dùng mốc lịch hiện tại do host cấp, cùng biên nhận chiến đấu
## đã kiểm tra đội chuẩn. Không sửa đàn, slot, bữa ăn hoặc tiến trình chiến dịch.
func owns_dom() -> bool:
	return state.get("dom_rescue", false) == true and state.dogs.has("dom") and state.claimed >= 82


func claim_weekly(current_week: int, battle: DogBattle) -> Dictionary:
	var receipt := Challenges.weekly_receipt(state.claimed, state.weekly_last_paid, current_week, battle, owns_dom())
	if not receipt.ok or not receipt.first_clear:
		return receipt
	state.weekly_last_paid = receipt.last_paid
	for key: String in ["coins", "treats"]:
		var previous: int = state[key]
		_add(key, int(receipt[key]))
		receipt[key] = int(state[key]) - previous
	acted.emit("weekly_reward", {"week": receipt.last_paid, "treats": receipt.treats, "coins": receipt.coins})
	return receipt


## Cún mới vào ngang cấp con thứ năm (chưa đủ năm thì ngang con thấp nhất).
func _join_level() -> int:
	var levels: Array = state.dogs.values().map(func(d: Dictionary) -> int: return d.level)
	levels.sort()
	levels.reverse()
	return levels[mini(TEAM_SIZE, levels.size()) - 1]


## Cún ngoài đội không tụt quá con thứ năm: cùng mức với cún mới về, nên đổi vào là dùng được.
## Không tăng được gì cho năm con mạnh nhất.
func _catch_up() -> void:
	var floor_level := _join_level()
	for id: String in state.dogs:
		state.dogs[id].level = maxi(state.dogs[id].level, floor_level)


# --- Thưởng ---

## Thưởng lần đầu của màn n. Người gọi chỉ gọi khi trận thắng.
## Temporary 1–5 deployment, retaining the saved party's order. Benched dogs grant
## neither synergies nor action slots. The saved team/builds and meal are never changed.
func restoration_squad(n: int, ids: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if n < 79 or n > 91 or GameData.stage(n).is_empty() or ids.is_empty() or ids.size() > TEAM_SIZE: return out
	var previous := -1
	for id: Variant in ids:
		if not id is String or not state.dogs.has(id): return []
		var index: int = state.team.find(id)
		if index <= previous: return []
		previous = index
	for id: String in ids:
		var unit := Progression.build_unit(id, state.dogs[id], state.slots, ids)
		unit.name = dog_name(id)
		unit.loaned = false
		_apply_meal(unit)
		out.append(unit)
	return out


func restoration_attempt_matches(n: int, proof: DogBattle) -> bool:
	return n >= 79 and n <= 91 and proof != null and (n!=91 or proof.gate_launch_valid()) and proof.restoration_matches(Progression.stage_for_battle(n), restoration_squad(n, proof.restoration_ids()), Progression.foe_pm(n))


func claim_stage(n: int, proof: DogBattle = null) -> Dictionary:
	if GameData.stage(n).is_empty():
		return _no("unknown")
	if n <= state.claimed:
		return _no("claimed")
	if n != state.claimed + 1:
		return _no("order")
	if n > max_open_stage():
		return _no("epilogue_pending")
	if n > SPACE_STAGE_COUNT and (not restoration_attempt_matches(n, proof) or not proof.restoration_finished() or proof.outcome != "won"):
		return _no("not_cleared")
	if n>=87 and n<=90 and not proof.consume_supply_receipt(): return _no("claimed")
	if n==91 and not proof.consume_gate_receipt(): return _no("claimed")
	var eco := GameData.economy()
	var rule: Dictionary = eco.stage_reward
	var reward := {"rice": _stage_rice(n), "stone": int(rule.stone), "shards": {}, "item": "", "tier": 0, "dog": ""}
	state.claimed = n
	_add("rice", reward.rice)
	_add("stone", reward.stone)
	if n % int(rule.boss_every) == 0:
		_give_shards(state.focus, rule.boss_shards, reward)
	if n % int(eco.story_shards.every) == 0:
		_give_shards(eco.story_shards.dog, eco.story_shards.amount, reward)
	if n <= eco.drops.size():
		reward.item = eco.drops[n - 1]
		reward.tier = 1
		for last: int in eco.drop_tier_last_stage:
			if n > last:
				reward.tier += 1
		_give_item(reward.item, reward.tier)
	for arrival: Dictionary in eco.arrivals:
		var recruit := arrival_id(arrival.dog)
		if arrival.stage == n and not state.dogs.has(recruit):
			state.dogs[recruit] = _new_dog(_join_level())
			if state.team.size() < TEAM_SIZE:
				state.team.append(recruit)
			if n == 82 and recruit == "dom": state.dom_rescue = true
			reward.dog = recruit
	return _yes({"reward": reward})


## Màn cũ đã qua ở bản trước: nhận lần lượt, chỉ đoạn liền từ màn đầu. Gọi lại không thêm gì.
func import_legacy(cleared: Array) -> void:
	for index: int in LEGACY_STAGES.size():
		if not LEGACY_STAGES[index] in cleared:
			return
		claim_stage(index + 1)


## Đồng bộ ngày. Lùi giờ máy: lấy ngày hiện tại làm mốc mới và khóa thưởng của ngày đó.
## Trả bản ghi của hôm nay, {} nếu giờ máy không đọc được.
func refresh_day() -> Dictionary:
	var today: Variant = _today.call() if _today.is_valid() else null
	if not _is_day(today):
		return {}
	var record := {}
	for entry: Dictionary in state.days:
		if entry.day == today:
			record = entry
	var rolled_back: bool = today < state.day
	if record.is_empty():
		record = {"day": today, "daily": rolled_back, "replays": GameData.economy().replay.per_day if rolled_back else 0}
		state.days.append(record)
		if state.days.size() > DAY_HISTORY:
			state.days.pop_front()
	elif rolled_back:
		record.daily = true
		record.replays = GameData.economy().replay.per_day
	state.day = today
	# Đếm ngày đã chơi, không cần liền nhau. Chỉ ngày mới hơn mọi ngày trước mới tính,
	# nên chỉnh giờ lùi rồi tiến lại không đếm thêm.
	if today > state.last_played:
		state.last_played = today
		state.played += 1
	if state.played >= MAY_DAY and state.claimed > 0 and not state.dogs.has(MAY_ID):
		state.dogs[MAY_ID] = _new_dog(_join_level())
		if state.team.size() < TEAM_SIZE:
			state.team.append(MAY_ID)
	return record


## The active day was accepted by refresh_day(). Its pre-v4 rule locks the day
## of a rollback, then permits normal earnings on the next genuinely unused day.
func _daily_for(record: Dictionary) -> Dictionary:
	if record.is_empty():
		return {}
	return Daily.open_day(record.get("quest_split", {}), record.day, state.played, record.day, record.daily)


func daily_status() -> Dictionary:
	return _daily_for(refresh_day())


## Only called from a campaign FightScreen after its native simulation ends.
func note_daily_fight(started_day: String, battle: DogBattle) -> void:
	var record := refresh_day()
	var ledger := _daily_for(record)
	if ledger.is_empty() or not ledger.split or ledger.finished:
		return
	var next := Daily.finish_battle(ledger, started_day, record.day, battle)
	if next != ledger:
		record.quest_split = next


## Old public API retained. Only the v4 split changes: on day 2+ an unplayed
## quest leaves one stage share unclaimed. There is never a fourth share.
func claim_daily(kind: String = "chest", displayed_day: String = "") -> Dictionary:
	var record := refresh_day()
	var ledger := _daily_for(record)
	if ledger.is_empty() or (displayed_day != "" and displayed_day != record.day):
		return _no("clock")
	if kind not in ["chest", "quest"]:
		return _no("unknown")
	if ledger[kind] or (kind == "quest" and not ledger.split):
		return _no("claimed")
	var got := Daily.claim(ledger, record.day, kind, state.claimed)
	if not got.ok:
		return _no("quest_pending")
	var reward := {"rice": got.rice, "stone": got.stone, "shards": {}, "coins": got.coins}
	record.quest_split = got.ledger
	# Retain the legacy "entire day paid" bit, not "opened the chest". This
	# also preserves refresh_day()'s fail-closed rollback on a partial ledger.
	record.daily = got.ledger.chest and (not got.ledger.split or got.ledger.quest)
	_add("rice", got.rice)
	_add("stone", got.stone)
	if got.coins > 0:
		_add("coins", got.coins)
	if got.shards > 0:
		_give_shards(state.focus, got.shards, reward)
	return _yes({"reward": reward})


## Đánh thắng lại màn n: 30% thưởng màn, 10 trận đầu mỗi ngày.
func replay_reward(n: int, proof: DogBattle = null) -> Dictionary:
	if n < 1 or n > state.claimed:
		return _no("not_cleared")
	if n>=87 and n<=91:
		if not restoration_attempt_matches(n,proof) or not proof.restoration_finished() or proof.outcome!="won":
			return _no("not_cleared")
		# A real terminal replay is used once even if clock/day cap grants nothing.
		if not (proof.consume_gate_receipt() if n==91 else proof.consume_supply_receipt()): return _no("claimed")
	var record := refresh_day()
	if record.is_empty():
		return _no("clock")
	var eco := GameData.economy()
	if record.replays >= eco.replay.per_day:
		return _no("cap")
	var reward := {
		"rice": Progression._mul(_stage_rice(n), eco.replay.reward_pm),
		"stone": Progression._mul(eco.stage_reward.stone, eco.replay.reward_pm),
	}
	record.replays += 1
	_add("rice", reward.rice)
	_add("stone", reward.stone)
	return _yes({"reward": reward})


## Quote is checked against current funds and recipient before either side
## changes. Failed operations never mutate state. Host saves both together.
func exchange_quote(kind: String, id: String = "") -> Dictionary:
	return ShopExchange.quote(state, kind, id)


func exchange_reward(requested: Dictionary) -> Dictionary:
	var offer := ShopExchange.verify(state, requested)
	if not offer.ok:
		return offer
	state[offer.currency] -= offer.cost
	if offer.kind == "stone":
		state.stone += offer.gain
	else:
		state.shards[offer.dog] = int(state.shards.get(offer.dog, 0))+int(offer.gain)
	acted.emit("exchange", {"kind": offer.kind, "dog": offer.dog,"cost": offer.cost,"gain":offer.gain})
	return _yes({"offer": offer})


## Mục tiêu kế tiếp: {kind, dog, level, missing, text}.
func next_goal() -> Dictionary:
	var best := ""
	for id: String in state.team:
		if state.dogs[id].level < GameData.economy().growth.max_level \
				and (best == "" or state.dogs[id].level < state.dogs[best].level):
			best = id
	if best == "":
		return {"kind": "done", "dog": "", "level": 0, "missing": 0, "text": "Cả đội đã tới cấp cao nhất."}
	var level: int = state.dogs[best].level
	var missing := maxi(0, Progression.level_cost(level) - int(state.rice))
	var name := dog_name(best)
	var text := "còn %s cơm nữa là %s lên cấp %d" % [group(missing), name, level + 1]
	if missing == 0:
		text = "đủ cơm để %s lên cấp %d" % [name, level + 1]
	return {"kind": "level", "dog": best, "level": level + 1, "missing": missing, "text": text}


func _stage_rice(n: int) -> int:
	var rule: Dictionary = GameData.economy().stage_reward
	return int(rule.rice_base) + int(rule.rice_per_stage) * n


func _add(key: String, amount: int) -> void:
	state[key] = mini(CAP, int(state[key]) + amount)


func _give_shards(dog_id: String, amount: int, reward: Dictionary) -> void:
	state.shards[dog_id] = mini(CAP, int(state.shards.get(dog_id, 0)) + amount)
	reward.shards[dog_id] = int(reward.shards.get(dog_id, 0)) + amount


func _give_item(item: String, tier: int) -> void:
	var key := "%s:%d" % [item, tier]
	state.bag[key] = int(state.bag.get(key, 0)) + 1


## Số kiểu Việt Nam: 3620 -> "3.620". Chỉ dùng cho số không âm.
static func group(value: int) -> String:
	var digits := str(value)
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return digits + out


static func _yes(extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": true, "reason": ""}
	out.merge(extra)
	return out


static func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
