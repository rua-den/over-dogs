extends RefCounted
## Lời giải thích kết quả, lấy từ sự kiện và số liệu thật của trận.

const UiTheme := preload("res://ui/ui_theme.gd")


## Con cún gục đầu tiên: {victim, killer, tick}; {} nếu không con nào gục.
static func first_fall(sim: DogBattle) -> Dictionary:
	for event: Dictionary in sim.events:
		for effect: Dictionary in event.effects:
			if effect.kind == "faint" and not sim.units[int(effect.unit)].is_foe:
				return {"victim": sim.units[int(effect.unit)], "killer": sim.units[int(event.actor)], "tick": event.tick}
	return {}


## {name, amount} của quái gây nhiều sát thương nhất lên đàn (tính theo tên).
static func top_foe(sim: DogBattle) -> Dictionary:
	var totals := {}
	for event: Dictionary in sim.events:
		if not sim.units[int(event.actor)].is_foe:
			continue
		var name := sim.units[int(event.actor)].name
		for effect: Dictionary in event.effects:
			if effect.kind == "damage" or effect.kind == "blocked":
				totals[name] = int(totals.get(name, 0)) + int(effect.amount)
	var best := {"name": "", "amount": 0}
	for name: String in totals:
		if totals[name] > best.amount:
			best = {"name": name, "amount": totals[name]}
	return best


static func reason_text(sim: DogBattle, start_cells: Array[int]) -> String:
	var foes_left := 0
	for unit: DogUnit in sim.units:
		if unit.is_foe and unit.hp > 0:
			foes_left += 1
	var won := sim.outcome == "won"
	if sim.stage.goal == "hold" and sim.reason != "elimination":
		var times := "Đàn giữ cọc %s giây, quái %s giây." % [UiTheme.seconds(sim.hold_ms[0]), UiTheme.seconds(sim.hold_ms[1])]
		return times if won else times + " Thử cho cún máu dày đứng gần cọc giữa và giữ cả hai bên."
	if won:
		return "Đàn đã đuổi hết quái."
	var fall := first_fall(sim)
	var top := top_foe(sim)
	var lines: Array[String] = []
	if sim.reason == "timeout":
		lines.append("Hết giờ mà còn %d quái: đàn đánh chưa đủ mạnh." % foes_left)
	if not fall.is_empty():
		var victim: DogUnit = fall.victim
		var killer: DogUnit = fall.killer
		lines.append("%s gục sớm nhất (giây %s) vì %s." % [victim.name,
				UiTheme.seconds(int(fall.tick) * DogBattle.TICK_MS), killer.name])
		@warning_ignore("integer_division")
		var row := start_cells[victim.id] / 5
		if killer.pattern == "boss":
			lines.append("Thử tách các cún ra để khỏi dính đòn lan.")
		elif victim.role == "do":
			# Con đỡ đòn gục trước thì lùi nó đi là vô lý.
			lines.append("Thử đặt cún hỗ trợ cạnh %s, hoặc lên cấp cho đàn." % victim.name)
		elif row < 5 and victim.range > 1:
			lines.append("Thử lùi %s xuống một hàng." % victim.name)
		elif killer.range > 1:
			lines.append("Thử đưa cún cắn đứng phía %s để áp sát sớm." % killer.name)
		elif row < 5:
			lines.append("Thử lùi %s một hàng, để cún đỡ đòn đứng trước." % victim.name)
		else:
			lines.append("Thử đặt cún đỡ đòn hoặc hỗ trợ cạnh %s." % victim.name)
	if top.amount > 0:
		lines.append("Gây đau nhất: %s (%d)." % [top.name, top.amount])
	return " ".join(lines)


## Một dòng đóng góp của một cún; chỉ kể số khác 0.
static func contribution(stat: Dictionary, set4: String) -> String:
	var parts: Array[String] = ["đánh %d" % stat.damage]
	if stat.shielded > 0:
		parts.append("che %d" % stat.shielded)
	if stat.healed > 0:
		parts.append("hồi %d" % stat.healed)
	if stat.gauge_given > 0:
		parts.append("cho thanh %d%%" % (stat.gauge_given / 10))
	if stat.gauge_cut > 0:
		parts.append("lùi quái %d%%" % (stat.gauge_cut / 10))
	match set4:
		"canh":
			parts.append("Canh Sân đỡ %d" % stat.set_value)
		"san":
			parts.append("Săn Đêm thêm %d" % stat.set_value)
		"chay":
			parts.append("Chạy Đồng +%d%% thanh đầu" % (stat.set_value / 10))
	return " · ".join(parts)
