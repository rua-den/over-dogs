extends RefCounted
## Lời giải thích kết quả, lấy từ sự kiện và số liệu thật của trận.

const UiTheme := preload("res://ui/ui_theme.gd")
const TacticalCue := preload("res://ui/battle_fx/tactical_cue.gd")


## Con cún gục đầu tiên: {victim, killer, tick}; {} nếu không con nào gục.
static func first_fall(sim: DogBattle) -> Dictionary:
	for event: Dictionary in sim.events:
		for effect: Dictionary in event.effects:
			if effect.kind == "faint" and not sim.units[int(effect.unit)].is_foe:
				return {"victim": sim.units[int(effect.unit)], "killer": sim.units[int(event.actor)], "source": effect.get("source", ""), "tick": event.tick}
	return {}


## {name, amount} của quái gây nhiều sát thương nhất lên đàn (tính theo tên).
static func top_foe(sim: DogBattle) -> Dictionary:
	var totals := {}
	for event: Dictionary in sim.events:
		if not sim.units[int(event.actor)].is_foe:
			continue
		var name := sim.units[int(event.actor)].name
		for effect: Dictionary in event.effects:
			if effect.get("source", "") != "kiln" and (effect.kind == "damage" or effect.kind == "blocked"):
				totals[name] = int(totals.get(name, 0)) + int(effect.amount)
	var best := {"name": "", "amount": 0}
	for name: String in totals:
		if totals[name] > best.amount:
			best = {"name": name, "amount": totals[name]}
	return best


## Chỉ kể chuyện đã xảy ra. Lời khuyên là việc của gợi ý đã được thử (ResultPanel.show_hint).
static func reason_text(sim: DogBattle, _start_cells: Array[int], include_top_foe: bool = true) -> String:
	var foes_left := 0
	for unit: DogUnit in sim.units:
		if unit.is_foe and unit.hp > 0:
			foes_left += 1
	var won := sim.outcome == "won"
	if sim.stage.goal == "hold" and sim.reason != "elimination":
		return OdLocale.text("Đàn giữ cọc %s giây, quái %s giây.", [UiTheme.seconds(sim.hold_ms[0]), UiTheme.seconds(sim.hold_ms[1])])
	if won:
		return OdLocale.text("Đàn đã đuổi hết quái.")
	var fall := first_fall(sim)
	var top := top_foe(sim)
	var lines: Array[String] = []
	if sim.reason == "timeout":
		lines.append(OdLocale.text("Hết giờ mà còn %d quái.", foes_left))
	if not fall.is_empty():
		lines.append(OdLocale.text("%s gục sớm nhất (giây %s) vì %s.", [fall.victim.name,
				UiTheme.seconds(int(fall.tick) * DogBattle.TICK_MS), OdLocale.text("gạch nóng") if fall.source == "kiln" else (OdLocale.text(fall.killer.name) if fall.killer.is_foe else fall.killer.name)]))
	if include_top_foe and top.amount > 0:
		lines.append(OdLocale.text("Gây đau nhất: %s (%d).", [OdLocale.text(top.name), top.amount]))
	return " ".join(lines)


## An extra observation, not advice. Main requests it only on the first forward loss.
## Counts positive HP damage and distinct actual recipients; shield hits stay separate.
static func first_loss_insight(sim: DogBattle) -> String:
	if sim.outcome != "lost" or not sim.stage.get("id") is int:
		return ""
	var n: int = sim.stage.id
	if TacticalCue.describe(n, sim.stage).is_empty():
		return ""
	if n == 8:
		if sim.stakes.is_empty():
			return ""
		var owned := 0
		var contested := 0
		for stake: Dictionary in sim.stakes:
			if stake.contested:
				contested += 1
			elif stake.owner == "ally":
				owned += 1
		return OdLocale.text("Cọc cuối ghi nhận: đàn %d · tranh chấp %d.", [owned, contested])
	if n == 10:
		for event: Dictionary in sim.events:
			if event.kind != "sweep" or sim.units[int(event.actor)].roster_id != "ho-ve":
				continue
			var touched := {}
			for effect: Dictionary in event.effects:
				var target: int = effect.unit
				if not sim.units[target].is_foe and effect.kind in ["damage", "blocked"] and int(effect.amount) > 0 and effect.get("source", "") != "kiln":
					touched[target] = true
			if touched.size() >= 2:
				return OdLocale.text("Quét giây %s trúng %d cún (máu/khiên).", [UiTheme.seconds(int(event.tick) * DogBattle.TICK_MS), touched.size()])
		return ""
	# Only actual stage-relevant crow/wisp or toad HP loss; no inferred initial-position cause.
	var tags: Array = ["crow", "wisp"] if n == 6 else (["crow"] if n == 9 else ["toad"])
	var totals := {}
	for event: Dictionary in sim.events:
		var foe: DogUnit = sim.units[int(event.actor)]
		if not foe.is_foe or not foe.tag in tags:
			continue
		for effect: Dictionary in event.effects:
			var target: int = effect.unit
			if effect.kind != "damage" or int(effect.amount) <= 0 or effect.get("source", "") == "kiln" or sim.units[target].is_foe:
				continue
			var detail: Dictionary = totals.get_or_add(foe.roster_id, {"name": foe.name, "hp": 0, "recipients": {}})
			detail.hp += int(effect.amount)
			detail.recipients[target] = true
	var best := {"name": "", "hp": 0, "recipients": {}}
	for id: String in totals:
		if totals[id].hp > best.hp:
			best = totals[id]
	if best.hp > 0:
		return OdLocale.text("%s gây mất %d máu ở %d cún.", [OdLocale.text(best.name), best.hp, best.recipients.size()])
	return ""


## Một dòng đóng góp của một cún; chỉ kể số khác 0.
static func contribution(stat: Dictionary, set4: String) -> String:
	var parts: Array[String] = [OdLocale.text("đánh %d", stat.damage)]
	if stat.shielded > 0:
		parts.append(OdLocale.text("che %d", stat.shielded))
	if stat.healed > 0:
		parts.append(OdLocale.text("hồi %d", stat.healed))
	if stat.gauge_given > 0:
		parts.append(OdLocale.text("cộng tổng %d%% thanh", stat.gauge_given / 10))
	if stat.gauge_cut > 0:
		parts.append(OdLocale.text("lùi tổng %d%% thanh quái", stat.gauge_cut / 10))
	match set4:
		"canh":
			parts.append(OdLocale.text("Canh Sân đỡ %d", stat.set_value))
		"san":
			parts.append(OdLocale.text("Săn Đêm thêm %d", stat.set_value))
		"chay":
			parts.append(OdLocale.text("Chạy Đồng +%d%% thanh đầu", stat.set_value / 10))
	return " · ".join(parts)


## One full gauge is worth one basic attack. Count only effective support.
## Ties keep formation order. Do not award an MVP in an idle battle.
static func mvp(sim: DogBattle, stats: Array) -> int:
	var best := -1
	var highest := 0
	for stat: Dictionary in stats:
		var actor := sim.units[int(stat.unit)]
		var tempo := Fx.mul(actor.power_m, int(stat.gauge_given) + int(stat.gauge_cut))
		var value := (int(stat.damage) + int(stat.healed) + int(stat.shielded)) * Fx.ONE + tempo
		if value > highest:
			highest = value
			best = actor.id
	return best
