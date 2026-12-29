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
const PAGE_CELLS := 100
const TIER_INK := [Color("#959b91"), Color("#76c47e"), Color("#81b8ef")]
var _focus_ring: StyleBoxFlat
var _track_panel: Control
var item_buttons: Dictionary = {}
var selected_action: Button
var detail_card: VBoxContainer
var grid: GridContainer
var owned_count := 0
var worn_count := 0
var page := 0
var page_count := 1


func back() -> void:
	if app.recovery_back():
		return
	if return_dog != "":
		app.go("dog", {"dog": return_dog})
	else:
		app.go("home")


func build() -> void:
	DogView.yard_backdrop(self)
	return_dog = args.get("return_dog", args.get("dog", ""))
	dog_id = args.get("dog", player.state.team[0])
	slot = args.get("slot", "collar")
	page = maxi(0, int(args.get("page", 0)))
	frame(OdLocale.text("Kho đồ"))
	# Local density adjustment, not a shared theme/scene change.
	body.add_theme_constant_override("separation", 4)
	(body.get_parent().get_parent() as VBoxContainer).add_theme_constant_override("separation", 4)
	_build_worn_preview()

	var people := ScrollContainer.new()
	people.follow_focus = true
	people.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	people.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body.add_child(people)
	var line := row(people, 4)
	var ring := UiTheme.box(Color.TRANSPARENT, UiTheme.INK, 2)
	ring.draw_center = false
	ring.set_expand_margin_all(-3)
	_focus_ring = ring
	for id: String in player.state.dogs:
		var node := tile(_show.bind(id, slot), Vector2(52, 52), [portrait(GameData.dog(id).art, 44)], id == dog_id)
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

	var tabs := row(body, 4)
	for key: String in GameData.SLOTS:
		var tab := button(OdLocale.text(SLOT_NAMES[key]), _select_track.bind(key), 56, 52)
		UiTheme.icon_only(tab, key, OdLocale.text(SLOT_NAMES[key]), 30)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.set_gold(tab, key == slot)
		tabs.add_child(tab)
		tab.focus_mode = Control.FOCUS_ALL
		tab.add_theme_stylebox_override("focus", _focus_ring)
		tab_buttons[key] = tab
		if args.get("focus_slot", "") == key:
			tab.grab_focus.call_deferred()
	var expander := button("", _toggle_track, 52, 52)
	expander.name = "UpgradeToggle"
	UiTheme.icon_only(expander, "upgrade", OdLocale.text("Nâng rãnh trang bị"), 27)
	expander.focus_mode = Control.FOCUS_ALL
	expander.add_theme_stylebox_override("focus", _focus_ring)
	tabs.add_child(expander)
	_build_tracks()
	_build_items()
	var quick := primary(OdLocale.text("Mặc nhanh cho %s", player.dog_name(dog_id)), _best)
	UiTheme.decorate(quick, "gear", 24)
	quick.focus_mode = Control.FOCUS_ALL
	quick.disabled = not app.unlocked("gear")
	var quick_ring := ring.duplicate() as StyleBoxFlat
	quick_ring.border_color = UiTheme.PRIMARY_INK
	quick.add_theme_stylebox_override("focus", quick_ring)
	paper_cards()
	if args.has("scroll_y"):
		(body.get_parent() as ScrollContainer).set_deferred("scroll_vertical", int(args.scroll_y))


func _toggle_track() -> void:
	_track_panel.visible = not _track_panel.visible


func _select_track(key: String) -> void:
	# Category is context, never a filter and never a request to upgrade.
	var next := {"dog": dog_id, "slot": key, "return_dog": return_dog, "page": page, "track_open": false}
	if get_viewport().gui_get_focus_owner() == tab_buttons[key]:
		next["focus_slot"] = key
	app.go("bag", next)


func _build_tracks() -> void:
	var tracks := card(body)
	_track_panel = tracks.get_parent()
	_track_panel.visible = bool(args.get("track_open", false))
	var key := slot
	var level: int = player.state.slots[key]
	var top: bool = level >= GameData.economy().growth.max_slot
	var cost := Progression.slot_cost(level)
	var line := row(tracks, 6)
	var icon := TextureRect.new()
	icon.texture = UiTheme.icon(key)
	icon.name = "UpgradeCategoryIcon"
	# Full-color category illustration retains its own contrasting keyline.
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
	node.focus_mode = Control.FOCUS_ALL
	node.add_theme_stylebox_override("focus", _focus_ring)
	track_buttons[key] = node


## Bản xem trước cố định giữa tiêu đề và phần chọn món: không nhận chạm, không chặn cuộn.
func _build_worn_preview() -> void:
	var head := _pinned_surface(6)
	var art: String = GameData.dog(dog_id).art
	var gear: Dictionary = player.state.dogs[dog_id].gear
	var view := DogView.make(art, 60, gear, "right")
	view.name = "WornDogPreview"
	head.add_child(view)
	if args.get("changed", false):
		view.celebrate()
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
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
	var caption := wrapped(OdLocale.text(SLOT_NAMES[slot]) + " · " + status if gear.has(slot) else status, 13, UiTheme.MUTED)
	caption.name = "WornGearStatus"
	words.add_child(caption)
	var current := Progression.stats(dog_id, player.state.dogs[dog_id], player.state.slots, player.state.team)
	var stats := row(words, 6)
	_stat_badge(stats, "hp", str(current.hp))
	_stat_badge(stats, "power", str(Fx.points(current.power_m)))
	_stat_badge(stats, "speed", str(current.speed))


func _pinned_surface(gap: int) -> HBoxContainer:
	var host := pinned_row(0)
	var surface := PanelContainer.new()
	surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := UiTheme.box(UiTheme.PANEL, UiTheme.BORDER, 1)
	skin.set_content_margin_all(0)
	skin.set_corner_radius_all(8)
	surface.add_theme_stylebox_override("panel", skin)
	host.add_child(surface)
	return row(surface, gap)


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
func _compare(box: Control, item: String, tier: int, wearing: bool, actor: String, category: String) -> void:
	var dog: Dictionary = player.state.dogs[actor]
	var trial := dog.duplicate(true)
	var one := {}
	one[category] = {"item": item, "tier": tier}
	var intrinsic := Progression.gear_bonus(one, player.state.slots)
	var base := _bonus_row(box, "Món này:", "GearBase")
	for stat: String in intrinsic:
		if intrinsic[stat] != 0:
			_stat_badge(base, stat, _signed_percent(intrinsic[stat]), UiTheme.INK)

	var replacing: bool = trial.gear.has(category) and not wearing
	if wearing:
		trial.gear.erase(category)
	else:
		trial.gear[category] = one[category]
	var before := Progression.stats(actor, dog, player.state.slots, player.state.team)
	var after := Progression.stats(actor, trial, player.state.slots, player.state.team)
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


# Emit compact runs, not an array per copy: large legacy stacks have bounded
# memory and keep precise counts. Worn tiles are first, including benched pups.
func _build_items() -> void:
	var runs: Array[Dictionary] = []
	var extras: Array[Dictionary] = []
	for owner: String in player.state.dogs:
		for category: String in GameData.SLOTS:
			var piece: Dictionary = player.state.dogs[owner].gear.get(category, {})
			if not piece.is_empty():
				runs.append({"item": piece.item, "tier": piece.tier, "owner": owner, "amount": 1})
				worn_count += 1
	owned_count = worn_count
	for entry: Dictionary in GameData.gear().items:
		for tier: int in [3, 2, 1]:
			var count: int = player.state.bag.get("%s:%d" % [entry.id, tier], 0)
			if count > 0:
				# Present every distinct spare before the rest of a large stack:
				# a billion collars must not bury the first pair of boots.
				runs.append({"item": entry.id, "tier": tier, "owner": "", "amount": 1, "stack": count})
				if count > 1:
					extras.append({"item": entry.id, "tier": tier, "owner": "", "amount": count - 1, "stack": count})
				owned_count += count
	runs.append_array(extras)
	@warning_ignore("integer_division")
	page_count = maxi(1, (owned_count + PAGE_CELLS - 1) / PAGE_CELLS)
	page = clampi(page, 0, page_count - 1)

	var head := _pinned_surface(4)
	var total := wrapped(OdLocale.text("%s món · %s đang mặc", [Player.group(owned_count), Player.group(worn_count)]), 15, UiTheme.PRIMARY, true)
	total.name = "InventoryCount"
	total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(total)
	if page_count > 1:
		_page_controls(head, "")

	grid = GridContainer.new()
	(body.get_parent() as ScrollContainer).follow_focus = true
	grid.name = "InventoryGrid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	body.add_child(grid)
	var start := page * PAGE_CELLS
	var end := start + PAGE_CELLS
	var cursor := 0
	for run: Dictionary in runs:
		var following := cursor + int(run.amount)
		for _copy: int in range(maxi(cursor, start), mini(following, end)):
			_gear_tile(run)
		cursor = following
		if cursor >= end:
			break
	var empty_style := UiTheme.box(UiTheme.PANEL, UiTheme.BORDER.darkened(0.25), 1)
	for i in range(grid.get_child_count(), PAGE_CELLS):
		var empty := Panel.new()
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.custom_minimum_size = Vector2(48, 52)
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.add_theme_stylebox_override("panel", empty_style)
		grid.add_child(empty)
	if page_count > 1:
		var foot := row(body, 4)
		foot.alignment = BoxContainer.ALIGNMENT_CENTER
		_page_controls(foot, "Bottom")


func _page_controls(head: Control, suffix: String) -> void:
	var before := button("", _page.bind(page - 1), 50, 50)
	UiTheme.icon_only(before, "back", OdLocale.text("Trang trước"), 20)
	before.name = "PreviousPage" + suffix
	before.focus_mode = Control.FOCUS_ALL
	before.add_theme_stylebox_override("focus", _focus_ring)
	before.disabled = page <= 0
	head.add_child(before)
	head.add_child(UiTheme.label(str(page + 1), 14, UiTheme.INK, true))
	var after := button("", _page.bind(page + 1), 50, 50)
	UiTheme.icon_only(after, "skip", OdLocale.text("Trang sau"), 20)
	after.name = "NextPage" + suffix
	after.focus_mode = Control.FOCUS_ALL
	after.add_theme_stylebox_override("focus", _focus_ring)
	after.disabled = page >= page_count - 1
	head.add_child(after)


func _page(number: int) -> void:
	app.go("bag", {"dog": dog_id, "slot": slot, "return_dog": return_dog, "page": clampi(number, 0, page_count - 1)})


func _gear_tile(run: Dictionary) -> void:
	var item: String = run.item
	var tier: int = run.tier
	var owner: String = run.owner
	var tile_node := tile(_inspect.bind(item, tier, owner, int(run.get("stack", 1)), grid.get_child_count()), Vector2(48, 52), [gear_icon(item, 37)])
	tile_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile_node.focus_mode = Control.FOCUS_ALL
	tile_node.add_theme_stylebox_override("focus", _focus_ring)
	tile_node.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.PANEL, TIER_INK[tier - 1], 2))
	var key := "%s:%d" % [item, tier]
	if owner != "":
		key += ":worn" if owner == dog_id else ":worn:" + owner
	var desc := "%s · %s" % [OdLocale.text(GameData.item(item).name), OdLocale.text(TIER_NAMES[tier])]
	if owner != "":
		desc += " · " + OdLocale.text("Cún đang mặc: %s", player.dog_name(owner))
		# Reserve the lower-right corner for the wearer without covering
		# the item silhouette in narrow portrait layouts.
		var art_column := tile_node.get_child(0) as VBoxContainer
		art_column.offset_right = -8
		art_column.offset_bottom = -4
		var badge := Panel.new()
		badge.name = "WearerBadge"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.PAPER_SELECTED, UiTheme.PAPER_INK, 2))
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.offset_left = -23
		badge.offset_top = -23
		badge.offset_right = -2
		badge.offset_bottom = -2
		tile_node.add_child(badge)
		var face := portrait(GameData.dog(owner).art, 19)
		badge.add_child(face)
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rank := UiTheme.label(["I","II","III"][tier - 1], 10, UiTheme.INK, true)
	rank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank.position = Vector2(4, 1)
	tile_node.add_child(rank)
	tile_node.tooltip_text = desc
	tile_node.accessibility_name = desc
	tile_node.set_meta("wearer", owner)
	tile_node.set_meta("item_key", key)
	grid.add_child(tile_node)
	if not item_buttons.has(key):
		item_buttons[key] = tile_node


func _inspect(item: String, tier: int, owner: String, stack_count: int, tile_index: int = -1) -> void:
	var data := GameData.item(item)
	var category: String = data.slot
	var actor := dog_id if owner.is_empty() else owner
	var wearing := not owner.is_empty()
	var current: Dictionary = player.state.dogs[actor].gear.get(category, {})
	var same: bool = not wearing and current.get("item") == item and current.get("tier") == tier
	var sheet := VBoxContainer.new()
	sheet.name = "GearDetail"
	sheet.add_theme_constant_override("separation", 5)
	detail_card = sheet
	var line := row(sheet, 7)
	line.add_child(gear_icon(item, 48))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var header := OdLocale.text(TIER_NAMES[tier]) + " · " + OdLocale.text(SLOT_NAMES[category])
	words.add_child(wrapped(header, 14, UiTheme.PRIMARY, true))
	var hint := OdLocale.text("Cún đang mặc: %s", player.dog_name(owner)) if wearing else OdLocale.text("Trong kho: %s · Cho %s", [Player.group(stack_count), player.dog_name(actor)])
	words.add_child(wrapped(hint, 14, UiTheme.INK))
	_compare(sheet, item, tier, wearing, actor, category)
	if app.unlocked("sets"):
		var counts := Progression.set_counts(player.state.dogs[actor].gear)
		for entry: Dictionary in GameData.gear().sets:
			if entry.id == data.set:
				var have: int = counts.get(entry.id, 0)
				sheet.add_child(wrapped("%s %d/4 · %s" % [OdLocale.text(entry.name), have, set_text(entry, have)], 13, UiTheme.MUTED))
	var other := wearing and owner != dog_id
	var verb := OdLocale.text("Xem %s", player.dog_name(owner)) if other else OdLocale.text("Cởi" if wearing else ("Đang mặc món này rồi." if same else "Mặc"))
	selected_action = button(verb, func() -> void:
		app.close_popup()
		if other:
			_show(owner, category)
		else:
			_wear("" if wearing else item, tier, category), 80, 52)
	UiTheme.decorate(selected_action, "team" if other else ("remove" if wearing else ("check" if same else "plus")), 22)
	selected_action.accessibility_name = verb
	selected_action.tooltip_text = verb
	selected_action.disabled = not other and (same or not app.unlocked("gear"))
	sheet.add_child(selected_action)
	# Bound the prose on shorter displays, but retain a centered inspector.
	var scroll := ScrollContainer.new()
	scroll.name = "GearDetailScroll"
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(280, minf(275.0, maxf(120.0, get_viewport_rect().size.y - 160.0)))
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(sheet)
	var dialog: Control = app.popup(OdLocale.text(data.name), [scroll], [["Đóng", func() -> void: pass]])
	if tile_index >= 0 and tile_index < grid.get_child_count():
		dialog.set_meta("return_focus_to", grid.get_child(tile_index).get_path())
	var buttons := dialog.find_children("*", "Button", true, false)
	# Keyboard focus must stay inside the sheet; opening it never equips an item.
	var first: Button = selected_action if not selected_action.disabled else buttons.back()
	var close: Button = buttons.back()
	for action: Button in buttons:
		action.focus_mode = Control.FOCUS_ALL
		action.set_meta("skill_focus_accept", true)
		action.add_theme_stylebox_override("focus", _focus_ring)
	first.focus_previous = close.get_path()
	first.focus_next = close.get_path()
	close.focus_previous = first.get_path()
	close.focus_next = first.get_path()
	# Directional keyboard navigation must not reach covered inventory controls.
	for action: Button in [first, close]:
		var next := first if action == close else close
		action.focus_neighbor_top = next.get_path()
		action.focus_neighbor_bottom = next.get_path()
		action.focus_neighbor_left = action.get_path()
		action.focus_neighbor_right = action.get_path()
	close.grab_focus()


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
	if focused == null or focused.disabled or not is_ancestor_of(focused):
		return
	get_viewport().set_input_as_handled()
	_keyboard_pick = dog_buttons.values().has(focused)
	focused.pressed.emit()


func _show(id: String, key: String, changed: bool = false) -> void:
	var next := {"changed": changed, "dog": id, "slot": key, "return_dog": return_dog}
	if changed:
		next.track_open = _track_panel.visible
		next.page = page
		next.scroll_y = (body.get_parent() as ScrollContainer).scroll_vertical
	if _keyboard_pick:
		next["focus_pup"] = id
	app.go("bag", next)


func _upgrade(key: String) -> void:
	if not app.unlocked("gear"):
		return
	if app.done(player.slot_up(key), "equip"):
		_show(dog_id, slot, true)


func _wear(item: String, tier: int, category: String) -> void:
	if not app.unlocked("gear"):
		return
	if app.done(player.equip(dog_id, category, item, tier), "equip"):
		_show(dog_id, category, true)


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
