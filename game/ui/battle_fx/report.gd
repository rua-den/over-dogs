extends RefCounted
## Lời giải thích kết quả, lấy từ sự kiện và số liệu thật của trận.

const UiTheme := preload("res://ui/ui_theme.gd")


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
static func reason_text(sim: DogBattle, _start_cells: Array[int]) -> String:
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
	if top.amount > 0:
		lines.append(OdLocale.text("Gây đau nhất: %s (%d).", [OdLocale.text(top.name), top.amount]))
	return " ".join(lines)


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
