extends "res://ui/screens/screen.gd"
## Kho đồ theo ô. Một rãnh nâng cấp của danh mục đang xem; mặc nhanh tại đây.

const SLOT_NAMES := {"collar": "Vòng cổ", "vest": "Áo", "band": "Khăn", "paws": "Giày"}
const TIER_NAMES: Array[String] = ["", "Thường", "Tốt", "Quý"]

## Keep navigation origin independent from the pup being dressed. Empty = yard.
var return_dog: String = ""
var dog_id: String = ""
var slot: String = "collar"
var dog_buttons: Dictionary = {}
var _keyboard_pick := false
var track_buttons: Dictionary = {}
var tab_buttons: Dictionary = {}
var item_buttons: Dictionary = {}


func back() -> void:
	if return_dog != "":
		app.go("dog", {"dog": return_dog})
	else:
		app.go("home")


func build() -> void:
	DogView.yard_backdrop(self)
	return_dog = args.get("return_dog", args.get("dog", ""))
	dog_id = args.get("dog", player.state.team[0])
	slot = args.get("slot", "collar")
	frame(OdLocale.text("Kho đồ"))
	_build_worn_preview()

	var people := ScrollContainer.new()
	people.follow_focus = true
	people.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	people.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body.add_child(people)
	var line := row(people, 6)
	var ring := UiTheme.box(Color.TRANSPARENT, UiTheme.INK, 2)
	ring.draw_center = false
	ring.set_expand_margin_all(-3)
	for id: String in player.state.dogs:
		var node := tile(_show.bind(id, slot), Vector2(58, 58), [portrait(GameData.dog(id).art, 48)], id == dog_id)
		var pup_name: String = player.dog_name(id)
		node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		node.accessibility_name = pup_name
		node.tooltip_text = pup_name
		node.focus_mode = Control.FOCUS_ALL
		node.add_theme_stylebox_override("focus", ring)
		line.add_child(node)
		dog_buttons[id] = node
		if id == dog_id:
			people.ensure_control_visible.call_deferred(node)
			if args.get("focus_pup", "") == id:
				node.grab_focus.call_deferred()

	var tabs := row(body, 6)
	for key: String in GameData.SLOTS:
		var tab := button(OdLocale.text(SLOT_NAMES[key]), _show.bind(dog_id, key), 56, 52)
		UiTheme.icon_only(tab, key, OdLocale.text(SLOT_NAMES[key]), 30)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.set_gold(tab, key == slot)
		tabs.add_child(tab)
		tab_buttons[key] = tab
	_build_tracks()
	_build_items()
	var quick := primary(OdLocale.text("Mặc nhanh cho %s", player.dog_name(dog_id)), _best)
	UiTheme.decorate(quick, "gear", 24)
	quick.focus_mode = Control.FOCUS_ALL
	quick.disabled = not app.unlocked("gear")
	var quick_ring := ring.duplicate() as StyleBoxFlat
	quick_ring.border_color = UiTheme.GOLD_INK
	quick.add_theme_stylebox_override("focus", quick_ring)
	paper_cards()


func _build_tracks() -> void:
	var tracks := card(body)
	var key := slot
	var level: int = player.state.slots[key]
	var top: bool = level >= GameData.economy().growth.max_slot
	var cost := Progression.slot_cost(level)
	var line := row(tracks, 6)
	var icon := TextureRect.new()
	icon.texture = UiTheme.icon(key)
	icon.name = "UpgradeCategoryIcon"
	# Gold line art is intended for forest panels; darken only this paper-card icon.
	icon.modulate = Color("#315346")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(28, 28)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	var heading := OdLocale.text("%s cấp %d", [OdLocale.text(SLOT_NAMES[key]), level]) if top else OdLocale.text("%s cấp %d → %d", [OdLocale.text(SLOT_NAMES[key]), level, level + 1])
	text.add_child(wrapped(heading, 14, UiTheme.INK, true))
	text.add_child(wrapped("Rãnh chung cả đàn", 12, UiTheme.MUTED))
	if not top:
		var prev := Progression.gear_bonus({key: {"tier":1}}, player.state.slots)
		var upgraded: Dictionary = player.state.slots.duplicate()
		upgraded[key] = level + 1
		var next := Progression.gear_bonus({key: {"tier":1}}, upgraded)
		var row_up := HBoxContainer.new()
		row_up.name = "UpgradePreview"
		text.add_child(row_up)
		for stat: String in prev:
			if next[stat] != prev[stat]:
				_stat_badge(row_up, stat, _signed_percent(next[stat] - prev[stat]), UiTheme.HP)
	var node := button(OdLocale.text("Tối đa") if top else OdLocale.text("Nâng %s", Player.group(cost)), _upgrade.bind(key), 92, 52)
	node.add_theme_font_size_override("font_size", 13)
	UiTheme.decorate(node, "check" if top else "stone", 20)
	node.tooltip_text = OdLocale.text("%s cấp %d\n%s", [OdLocale.text(SLOT_NAMES[key]), level, OdLocale.text("Tối đa") if top else OdLocale.text("Nâng: %s đá", Player.group(cost))])
	node.accessibility_name = node.tooltip_text
	node.disabled = top or player.state.stone < cost or not app.unlocked("gear")
	UiTheme.set_gold(node, not node.disabled)
	line.add_child(node)
	if not top:
		text.add_child(wrapped(OdLocale.text("Đá rèn %s/%s", [Player.group(player.state.stone), Player.group(cost)]), 12, UiTheme.MUTED))
	if not app.unlocked("gear"):
		text.add_child(wrapped("Trang bị chưa mở.", 12, UiTheme.MUTED))
	track_buttons[key] = node


## Bản xem trước cố định giữa tiêu đề và phần chọn món: không nhận chạm, không chặn cuộn.
func _build_worn_preview() -> void:
	var head := pinned_row(10)
	var art: String = GameData.dog(dog_id).art
	var gear: Dictionary = player.state.dogs[dog_id].gear
	var view := DogView.make(art, 112, gear, "right")
	view.name = "WornDogPreview"
	head.add_child(view)
	if args.get("changed", false):
		view.celebrate()
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(words)
	var dog_name := wrapped(player.dog_name(dog_id), 17, UiTheme.INK, true)
	dog_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	dog_name.text = player.dog_name(dog_id)
	words.add_child(dog_name)
	var status := OdLocale.text("Chưa mặc %s", OdLocale.text(SLOT_NAMES[slot]).to_lower())
	if gear.has(slot):
		var item: String = gear[slot].item
		status = OdLocale.text("Đang mặc: %s", OdLocale.text(GameData.item(item).name))
		if not DogView.has_item_art(art, item):
			status += OdLocale.text(" · Chưa có hình cho cún này")
	var caption := wrapped(status, 13, UiTheme.MUTED)
	caption.name = "WornGearStatus"
	words.add_child(caption)
	var current := Progression.stats(dog_id, player.state.dogs[dog_id], player.state.slots, player.state.team)
	var stats := row(words, 6)
	_stat_badge(stats, "hp", str(current.hp))
	_stat_badge(stats, "power", str(Fx.points(current.power_m)))
	_stat_badge(stats, "speed", str(current.speed))


func _stat_badge(line: Control, stat: String, amount: String, color: Color = UiTheme.INK) -> void:
	# Keep a stat icon and its value together when a narrow card wraps.
	var cluster := HBoxContainer.new()
	cluster.add_theme_constant_override("separation", 3)
	line.add_child(cluster)
	var icon := TextureRect.new()
	icon.texture = load("res://ui/icons/stats/%s.svg" % stat)
	icon.custom_minimum_size = Vector2(18, 18)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cluster.add_child(icon)
	var value := UiTheme.label(amount, 13, color, true)
	value.tooltip_text = OdLocale.text({"hp": "Máu", "power": "Lực", "speed": "Tốc"}[stat])
	value.accessibility_name = value.tooltip_text + " " + amount
	cluster.add_child(value)


# Fractions from Progression.gear_bonus use 1/20000. Preserve half-slot values
# (e.g. 2.875%) and localized decimal punctuation instead of rounding them away.
static func _signed_percent(amount: int) -> String:
	var number := ("%.3f" % (float(amount) / 200.0)).rstrip("0").rstrip(".")
	if OdLocale.language != "en":
		number = number.replace(".", ",")
	return ("+" if amount > 0 else "") + number + "%"


func _bonus_row(box: Control, heading: String, identity: String) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = identity
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 2)
	box.add_child(flow)
	flow.add_child(UiTheme.label(OdLocale.text(heading), 13, UiTheme.MUTED))
	return flow


# Keep the item bonus separate from the full-build prediction when equipped,
# replaced or removed. Neither the comparison nor own-item stats change Player.
func _compare(box: Control, item: String, tier: int, wearing: bool) -> void:
	var dog: Dictionary = player.state.dogs[dog_id]
	var trial := dog.duplicate(true)
	var one := {}
	one[slot] = {"item": item, "tier": tier}
	var intrinsic := Progression.gear_bonus(one, player.state.slots)
	var base := _bonus_row(box, "Món này:", "GearBase")
	for stat: String in intrinsic:
		if intrinsic[stat] != 0:
			_stat_badge(base, stat, _signed_percent(intrinsic[stat]), UiTheme.INK)

	var replacing: bool = trial.gear.has(slot) and not wearing
	if wearing:
		trial.gear.erase(slot)
	else:
		trial.gear[slot] = one[slot]
	var before := Progression.stats(dog_id, dog, player.state.slots, player.state.team)
	var after := Progression.stats(dog_id, trial, player.state.slots, player.state.team)
	var diff := {"hp": after.hp - before.hp, "power": Fx.points(after.power_m) - Fx.points(before.power_m),
			"speed": after.speed - before.speed}
	var net := _bonus_row(box, "Khi cởi:" if wearing else ("Khi thay:" if replacing else "Khi mặc:"), "GearDelta")
	for stat: String in diff:
		var value: int = diff[stat]
		if value != 0:
			_stat_badge(net, stat, "%+d" % value, UiTheme.HP if value > 0 else UiTheme.HP_LOW)
	if net.get_child_count() == 1:
		net.add_child(UiTheme.label("±0", 13, UiTheme.MUTED))

	var old_sets := Progression.set_counts(dog.gear)
	var new_sets := Progression.set_counts(trial.gear)
	for entry: Dictionary in GameData.gear().sets:
		var old_two: bool = int(old_sets.get(entry.id, 0)) >= 2
		var new_two: bool = int(new_sets.get(entry.id, 0)) >= 2
		if old_two != new_two:
			var pm := int(entry.two.pm) * 20 * (1 if new_two else -1)
			var set_row := _bonus_row(box, "Bộ 2/4:", "GearSet_" + entry.id)
			set_row.add_child(UiTheme.label(OdLocale.text(entry.name), 13, UiTheme.MUTED))
			_stat_badge(set_row, entry.two.stat, _signed_percent(pm), UiTheme.HP if new_two else UiTheme.HP_LOW)
		if before.set4 != after.set4 and (entry.four == before.set4 or entry.four == after.set4):
			var gain: bool = entry.four == after.set4
			box.add_child(wrapped(("+ " if gain else "− ") + OdLocale.text(entry.name) + " 4/4", 13, UiTheme.HP if gain else UiTheme.HP_LOW, true, true))


func _build_items() -> void:
	var worn: Dictionary = player.state.dogs[dog_id].gear.get(slot, {})
	body.add_child(wrapped("Đang mặc", 14, UiTheme.GOLD, true))
	if not worn.is_empty():
		_item_row(worn.item, worn.tier, 1, true)
	else:
		body.add_child(wrapped("Ô này đang trống.", 13, UiTheme.MUTED))
	body.add_child(wrapped("Trong kho", 14, UiTheme.GOLD, true))
	var found := false
	for entry: Dictionary in GameData.gear().items:
		if entry.slot != slot:
			continue
		for tier: int in [3, 2, 1]:
			var count: int = player.state.bag.get("%s:%d" % [entry.id, tier], 0)
			if count > 0:
				found = true
				_item_row(entry.id, tier, count, false, worn.get("item") == entry.id and worn.get("tier") == tier)
	if not found:
		body.add_child(wrapped(OdLocale.text("Chưa có %s nào. Qua màn mới sẽ có thêm.", OdLocale.text(SLOT_NAMES[slot]).to_lower()), 14,
				UiTheme.MUTED, false, true))


func _item_row(item: String, tier: int, count: int, wearing: bool, same_as_worn: bool = false) -> void:
	var data := GameData.item(item)
	var box := card(body, UiTheme.GOLD if wearing else [Color("#8b8f7a"), Color("#3f9a5b"), Color("#3a7fc4")][tier - 1])
	var line := row(box)
	line.add_child(gear_icon(item, 48))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	words.add_child(wrapped("%s%s" % [OdLocale.text(data.name), "" if wearing else " ×%d" % count], 15, UiTheme.INK, true))
	var about := OdLocale.text(TIER_NAMES[tier])
	if app.unlocked("sets"):
		for entry: Dictionary in GameData.gear().sets:
			if entry.id == data.set:
				about += OdLocale.text(" · bộ ") + OdLocale.text(entry.name)
	words.add_child(wrapped(about, 13, UiTheme.MUTED))
	var node := button(OdLocale.text("Cởi" if wearing else "Mặc"), _wear.bind("" if wearing else item, tier), 72, 52)
	UiTheme.icon_only(node, "remove" if wearing else ("check" if same_as_worn else "plus"), OdLocale.text("Cởi" if wearing else ("Đang mặc món này rồi." if same_as_worn else "Mặc")), 28)
	node.disabled = same_as_worn
	line.add_child(node)
	_compare(box, item, tier, wearing)
	if wearing and app.unlocked("sets"):
		var counts := Progression.set_counts(player.state.dogs[dog_id].gear)
		for entry: Dictionary in GameData.gear().sets:
			if entry.id == data.set:
				var have: int = counts.get(entry.id, 0)
				box.add_child(wrapped("%s %d/4 · %s" % [OdLocale.text(entry.name), have, set_text(entry, have)], 13,
					UiTheme.GOLD if have >= 2 else UiTheme.MUTED))
	item_buttons["%s:%d%s" % [item, tier, ":worn" if wearing else ""]] = node


static func set_text(entry: Dictionary, count: int) -> String:
	var stat: String = {"hp": "máu", "power": "lực", "speed": "tốc"}[entry.two.stat]
	var four: String = {"canh": "khiên khi nguy", "chay": "vào trận nửa thanh", "san": "đòn đầu +40%"}[entry.four]
	@warning_ignore("integer_division")
	var percent: int = int(entry.two.pm) / 10
	return OdLocale.text("2 món +%d%% %s%s, 4 món %s", [percent, OdLocale.text(stat), OdLocale.text(" (đang có)") if count >= 2 else "", OdLocale.text(four)])


## The screen receives input ahead of Main's unfocused Enter => primary shortcut.
## Never consume a modal's shortcut or change gear when selecting a portrait.
func _input(event: InputEvent) -> void:
	if app == null or app.overlay != null or not event.is_action_pressed("ui_accept"):
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused == null or not dog_buttons.values().has(focused):
		return
	get_viewport().set_input_as_handled()
	_keyboard_pick = true
	focused.pressed.emit()


func _show(id: String, key: String, changed: bool = false) -> void:
	var next := {"changed": changed, "dog": id, "slot": key, "return_dog": return_dog}
	if _keyboard_pick:
		next["focus_pup"] = id
	app.go("bag", next)


func _upgrade(key: String) -> void:
	if not app.unlocked("gear"):
		return
	if app.done(player.slot_up(key), "equip"):
		_show(dog_id, slot, true)


func _wear(item: String, tier: int) -> void:
	if not app.unlocked("gear"):
		return
	if app.done(player.equip(dog_id, slot, item, tier), "equip"):
		_show(dog_id, slot, true)


func _best() -> void:
	if not app.unlocked("gear"):
		return
	if wear_best(player, dog_id) > 0:
		app.save_now()
		app.play("equip")
		_show(dog_id, slot, true)
	else:
		app.show_toast("Đang mặc bộ tốt nhất rồi.")


## Thử mọi cách ráp từ đồ đang mặc và trong túi, lấy cái mạnh nhất. Trả số ô đã đổi.
static func wear_best(who: Player, id: String) -> int:
	var dog: Dictionary = who.state.dogs[id]
	var choices := {}
	for key: String in GameData.SLOTS:
		var list: Array = [{}]
		if dog.gear.has(key):
			list = [dog.gear[key].duplicate()]
		for owned: String in who.state.bag:
			var item := owned.get_slice(":", 0)
			if GameData.item(item).slot == key:
				list.append({"item": item, "tier": int(owned.get_slice(":", 1))})
		choices[key] = list
	var best: Dictionary = dog.gear.duplicate()
	var best_score := _score(who, id, dog, best)
	for a: Dictionary in choices.collar:
		for b: Dictionary in choices.vest:
			for c: Dictionary in choices.band:
				for d: Dictionary in choices.paws:
					var gear := {}
					for pair: Array in [["collar", a], ["vest", b], ["band", c], ["paws", d]]:
						if not pair[1].is_empty():
							gear[pair[0]] = pair[1]
					var score := _score(who, id, dog, gear)
					if score > best_score:
						best_score = score
						best = gear
	var changed := 0
	for key: String in best:
		if dog.gear.get(key, {}) != best[key] and who.equip(id, key, best[key].item, best[key].tier).ok:
			changed += 1
	return changed


## Cún trong đội được lợi nhất nếu mặc thêm món này; "" nếu không ai mạnh hơn.
static func best_wearer(who: Player, item: String, tier: int) -> String:
	if who.state.bag.get("%s:%d" % [item, tier], 0) < 1:
		return ""
	var slot: String = GameData.item(item).slot
	var best := ""
	var best_gain := 1.001
	for id: String in who.state.team:
		var dog: Dictionary = who.state.dogs[id]
		var gear: Dictionary = dog.gear.duplicate()
		gear[slot] = {"item": item, "tier": tier}
		var gain := _score(who, id, dog, gear) / _score(who, id, dog, dog.gear)
		if gain > best_gain:
			best_gain = gain
			best = id
	return best


## Máu × lực × tốc, bộ 4 món tính thêm 10%.
static func _score(who: Player, id: String, dog: Dictionary, gear: Dictionary) -> float:
	var build := {"level": dog.level, "star": dog.star, "gear": gear}
	var stats := Progression.stats(id, build, who.state.slots, who.state.team)
	return float(stats.hp) * float(stats.power_m) * float(stats.speed) * (1.1 if stats.set4 != "" else 1.0)
