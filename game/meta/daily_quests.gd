class_name DailyQuests
extends RefCounted
## Pure, candidate-only ledger. Save the new ledger and all payouts atomically.
## Until a host owns that write, do NOT apply this alongside Player.claim_daily().
## Provisional: from played day 2 a chest alone gives 2, not 3, stage rewards.
## Finishing one regular campaign battle that day (a loss counts) earns the other
## stage reward and one coin. Replay income remains untouched. No catching up.

## Thu nhập nhiệm vụ ngày đứng tại chặng gốc dù vẫn tính trận thường sau màn 60.
const MAX_STAGE := 60
const QUEST_COINS := 1

## today/latest_day use Player's SAME calendar, not a separate UTC midnight.
## latest_day is the maximum already visited date, never the last wall-clock read.
## legacy_paid=true means the old combined chest was paid, NOT the new chest bit.
static func open_day(previous: Dictionary, today: String, played: int, latest_day: String,
		legacy_paid: bool) -> Dictionary:
	if not _date_ok(today) or played < 1 or (not latest_day.is_empty() and
			(not _date_ok(latest_day) or today < latest_day)):
		return {}
	if not previous.is_empty() and (not _valid(previous) or today < String(previous.day)):
		return {}
	var same: bool = previous.get("day", "") == today
	var ledger := previous.duplicate(true) if same else {
		"day": today, "split": played >= 2, "basis": 0, "chest": false,
		"quest": false, "finished": false,
	}
	if legacy_paid: # Old saves already received all 3 shares plus base resources.
		ledger.chest = true
		ledger.quest = true
	return ledger


## Supply the exact calendar day captured by the campaign route when the fight
## was entered. An old battle result cannot be reused on the new day.
static func finish_battle(ledger: Dictionary, started_day: String, today: String,
		battle: DogBattle) -> Dictionary:
	if not _valid(ledger) or started_day != today or today != ledger.day:
		return ledger.duplicate(true)
	if not ledger.split or ledger.quest or ledger.finished or battle == null:
		return ledger.duplicate(true)
	if battle.outcome not in ["won", "lost", "draw"]:
		return ledger.duplicate(true)
	var stage_id: Variant = battle.stage.get("id")
	if typeof(stage_id) != TYPE_INT or int(stage_id) < 1 or int(stage_id) > GameData.stage_count():
		return ledger.duplicate(true)
	# Only a regular encounter, not tower, weekly, practice or a compact test
	# fixture carrying a campaign-looking integer. Accept its actual win OR loss.
	if battle.stage != Progression.stage_for_battle(int(stage_id)):
		return ledger.duplicate(true)
	var next := ledger.duplicate(true)
	next.finished = true
	return next


## Returns {ok,ledger,rice,stone,shards,coins}. No focus selection, payout,
## Player/save mutation, reset or clock read happens here. On first payout of
## either kind snapshot stage; a subsequent level-up cannot raise today's cap.
static func claim(ledger: Dictionary, today: String, kind: String, cleared: int) -> Dictionary:
	var result := {"ok": false, "ledger": ledger.duplicate(true), "rice": 0, "stone": 0,
		"shards": 0, "coins": 0}
	if not _valid(ledger) or today != ledger.day or cleared < 0 or cleared > GameData.stage_count():
		return result
	if kind != "chest" and kind != "quest":
		return result
	if ledger[kind] or (kind == "quest" and (not ledger.split or not ledger.finished)):
		return result
	var next: Dictionary = result.ledger
	var n := int(next.basis)
	if n == 0:
		n = clampi(cleared, 1, MAX_STAGE)
		next.basis = n
	next[kind] = true
	var eco := GameData.economy()
	var total := int(eco.daily.chest_stage_rewards)
	var shares := 1 if kind == "quest" else total - (1 if ledger.split else 0)
	result.rice = shares * (int(eco.stage_reward.rice_base) + int(eco.stage_reward.rice_per_stage) * n)
	result.stone = shares * int(eco.stage_reward.stone)
	if kind == "chest":
		result.stone += int(eco.daily.stone)
		result.shards = int(eco.daily.shards)
	else:
		result.coins = QUEST_COINS
	result.ok = true
	return result


static func _valid(ledger: Dictionary) -> bool:
	var day: Variant = ledger.get("day")
	if not (day is String) or not _date_ok(day):
		return false
	for key: String in ["split", "chest", "quest", "finished"]:
		if typeof(ledger.get(key)) != TYPE_BOOL:
			return false
	# JSON deserializes whole numbers as floats. Reject fractions and overflow.
	var raw: Variant = ledger.get("basis")
	if not (raw is int or raw is float) or not is_finite(float(raw)) \
			or float(raw) < 0 or float(raw) > MAX_STAGE or float(raw) != floorf(float(raw)):
		return false
	# A single paid share must have a frozen basis. A migrated legacy full payout
	# closes both without inventing a stage that an older client never recorded.
	if int(raw) == 0 and ledger.chest != ledger.quest:
		return false
	if int(raw) > 0 and not (ledger.chest or ledger.quest):
		return false
	if not ledger.split and ledger.finished:
		return false
	if ledger.quest and not ledger.finished and not ledger.chest:
		return false
	return true


static func _date_ok(s: String) -> bool:
	if s.length() != 10 or s.substr(4, 1) != "-" or s.substr(7, 1) != "-":
		return false
	var digits := s.replace("-", "")
	if digits.length() != 8 or not digits.is_valid_int():
		return false
	var year := int(s.substr(0, 4))
	var month := int(s.substr(5, 2))
	var d := int(s.substr(8, 2))
	if year < 1970 or year > 9999 or month < 1 or month > 12:
		return false
	var months := [31, 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28,
		31,30,31,30,31,31,30,31,30,31]
	return d >= 1 and d <= int(months[month - 1])
