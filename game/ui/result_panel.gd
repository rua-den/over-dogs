extends Control
## Kết quả phủ lên bàn đã đứng yên: thắng thua, vì sao, ai làm được gì.

signal replay_pressed
signal formation_pressed
signal list_pressed
signal home_pressed
signal hint_pressed
signal recovery_pressed
signal next_pressed

const UiTheme := preload("res://ui/ui_theme.gd")
const Lamps := preload("res://ui/paired_lamps.gd")
const Supply := preload("res://ui/supply_display.gd")
const Relay := preload("res://ui/relay_display.gd")
const Report := preload("res://ui/battle_fx/report.gd")
const TITLES := {"won": "THẮNG", "lost": "THUA"}

var shown: Dictionary = {}
var mvp_id := -1
var title_label: Label
var seconds_label: Label
var reason_label: Label
var learning_label: Label
var rows: Array[Label] = []
var replay_button: Button
var formation_button: Button
var list_button: Button
var home_button: Button
var next_button: Button
var stats_button: Button
var stats_scroll: ScrollContainer
var stats_actions: HBoxContainer
var receipt_note: Label
## Gợi ý đã được thử, do màn gốc đưa vào sau khi thua.
var hint_label: Label
var hint_button: Button
var recovery_button: Button
var recovery_label: Label
## Nút được tô nổi: việc nên làm tiếp. Bàn phím cũng bắt đầu từ nút này.
var lead_button: Button

var _column: VBoxContainer
var _choices: HBoxContainer
var _hint_slot: VBoxContainer
var _loss_actions: HBoxContainer
var _direct_receipt := false
var _expedition := false


func _badge(id: String, side: int) -> TextureRect:
	var badge := TextureRect.new()
	badge.texture = UiTheme.icon(id)
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	badge.custom_minimum_size = Vector2(side, side)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return badge


func build(sim: DogBattle, stage_name: String, squad: Array[Dictionary], start_cells: Array[int], route: String = "campaign", receipt_label: String = "", first_loss: bool = false) -> void:
	shown = sim.result()
	_expedition = route == "expedition"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.08, 0.1, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := UiTheme.panel_box(UiTheme.PANEL, UiTheme.BORDER)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(292 if sim.stage.goal == "relay" or Lamps.is_garden(sim.stage) or Supply.active(sim.stage) else 336, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	_column = column
	title_label = UiTheme.label(TITLES.get(shown.outcome, ""), 34, UiTheme.PRIMARY if shown.outcome == "won" else UiTheme.LOSS, true)
	seconds_label = UiTheme.label(OdLocale.text("%s · %s giây", [stage_name,
			UiTheme.seconds(int(shown.ticks) * DogBattle.TICK_MS)]), 14, UiTheme.MUTED)
	# When the first-loss lesson has a measured stage-relevant HP-only observation,
	# keep time/first fall but avoid the old unqualified HP+shield total beside it.
	var observation := Report.first_loss_insight(sim) if first_loss and route == "campaign" and shown.outcome == "lost" else ""
	var include_top: bool = observation.is_empty() or not sim.stage.get("id") in [6,9,11]
	var reason := Lamps.result_line(shown,sim) if sim.stage.goal == "paired_repair" else (Relay.result(shown) if sim.stage.goal == "relay" else Report.reason_text(sim, start_cells, include_top))
	if Supply.active(sim.stage): reason = Supply.result_line(shown,sim)
	reason_label = UiTheme.label(reason,14)
	if Supply.active(sim.stage): reason_label.accessibility_name=reason
	var heading := HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_child(_badge("check" if shown.outcome == "won" else "paw", 32))
	heading.add_child(title_label)
	column.add_child(heading)
	for line: Label in [seconds_label, reason_label]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(265 if sim.stage.goal == "relay" or Lamps.is_garden(sim.stage) or Supply.active(sim.stage) else 300, 0)
		column.add_child(line)
	if not observation.is_empty():
		learning_label = UiTheme.label(observation, 13, UiTheme.PRIMARY, true)
		learning_label.name = "FirstLossObservation"
		learning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		learning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		learning_label.custom_minimum_size = Vector2(300, 0)
		learning_label.accessibility_name = observation
		column.add_child(learning_label)
	mvp_id = Report.mvp(sim, shown.stats)
	if mvp_id >= 0:
		var winner := HBoxContainer.new()
		winner.name = "MatchMVP"
		winner.alignment = BoxContainer.ALIGNMENT_CENTER
		winner.add_child(_badge("star", 24))
		var loaned: bool = mvp_id < squad.size() and bool(squad[mvp_id].get("loaned", false))
		if loaned:
			var loan_badge := _badge("loan", 20)
			loan_badge.name = "MvpLoanBadge"
			winner.add_child(loan_badge)
		var mvp_name := UiTheme.label("MVP  ·  " + sim.units[mvp_id].name + (OdLocale.text(" · Mượn") if loaned else ""), 15, UiTheme.GOLD, true)
		mvp_name.name = "MvpName"
		winner.add_child(mvp_name)
		column.add_child(winner)
	# Keep the initial result focused: two obvious choices, not a combat setup menu.
	stats_scroll = ScrollContainer.new()
	stats_scroll.custom_minimum_size = Vector2(0, 174)
	stats_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stats_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	stats_scroll.follow_focus = true
	column.add_child(stats_scroll)
	var stats_column := VBoxContainer.new()
	stats_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_scroll.add_child(stats_column)
	for i: int in shown.stats.size():
		var stat: Dictionary = shown.stats[i]
		var unit := sim.units[int(stat.unit)]
		var was_loaned := bool(squad[i].get("loaned", false))
		var who := UiTheme.label(unit.name + (OdLocale.text(" · Mượn") if was_loaned else "") + (OdLocale.text(" (gục)") if unit.hp <= 0 else ""), 13, UiTheme.GOLD, true)
		who.name = "ContributionName_%d" % i
		# Tên do chủ đàn đặt có thể dài 12 ký tự, cộng nhãn "gục".
		# Giữ đúng tên, xuống dòng trong cột; không làm cả hộp kết quả rộng hơn màn.
		who.custom_minimum_size = Vector2(104, 0)
		who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var what := UiTheme.label(Report.contribution(stat, String(squad[i].set4)), 12)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.custom_minimum_size = Vector2(160, 0)
		if stat.gauge_given > 0 or stat.gauge_cut > 0:
			what.tooltip_text = OdLocale.text("Tổng thanh lượt trong cả trận; có thể vượt 100%.")
			what.accessibility_name = what.text + " · " + what.tooltip_text
		var row := HBoxContainer.new()
		row.add_child(who)
		var icon := "sword"
		if stat.healed > 0:
			icon = "heart"
		elif stat.shielded > 0:
			icon = "shield"
		elif stat.gauge_given > 0 or stat.gauge_cut > 0:
			icon = "bolt"
		row.add_child(_badge(icon, 19))
		row.add_child(what)
		stats_column.add_child(row)
		rows.append(what)
	_hint_slot = VBoxContainer.new()
	column.add_child(_hint_slot)
	# Campaign defeats keep the next tactical action visible without opening Stats.
	# If a verified hint arrives, both tactical actions share one compact row.
	if route == "campaign" and shown.outcome == "lost":
		_loss_actions = HBoxContainer.new()
		_loss_actions.add_theme_constant_override("separation", 6)
		column.add_child(_loss_actions)
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 6)
	column.add_child(choices)
	_choices = choices
	var label := OdLocale.text("Về tháp" if route == "tower" else ("Về trang trùm tuần" if route == "weekly" else "Về sân"))
	home_button = UiTheme.button(label, func() -> void: home_pressed.emit(), Vector2(64, 52))
	home_button.accessibility_name = label
	home_button.tooltip_text = label
	UiTheme.decorate(home_button, "back" if route in ["tower", "weekly"] else "home", 22)
	# Thua chiến dịch: việc tiếp theo là đổi cách đánh, không phải về sân.
	UiTheme.set_gold(home_button, not _expedition and _loss_actions == null)
	lead_button = home_button
	stats_button = UiTheme.button(OdLocale.text("Thống kê"), _toggle_stats, Vector2(64, 52))
	stats_button.accessibility_name = stats_button.text
	stats_button.tooltip_text = stats_button.text
	UiTheme.decorate(stats_button, "log", 22)
	for node: Button in [home_button, stats_button]:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choices.add_child(node)

	# Campaign reward is already credited by Main. The optional receipt stays
	# discoverable here and at the yard; it is not a second claim.
	if route == "campaign" and shown.outcome == "won":
		_direct_receipt = not receipt_label.is_empty()
		list_button = UiTheme.button(receipt_label if _direct_receipt else OdLocale.text("Xem phần thưởng"), func() -> void: list_pressed.emit(), Vector2(64, 52))
		list_button.accessibility_name = list_button.text
		list_button.tooltip_text = list_button.text
		UiTheme.decorate(list_button, "chest", 22)
		column.add_child(list_button)
		receipt_note = UiTheme.label(OdLocale.text("Xem phần thưởng tại sân."), 13, UiTheme.MUTED)
		receipt_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(receipt_note)
	elif _expedition:
		# A result cannot replay the old sim after a win. Both choices reopen
		# the next canonical unsettled wave using Main's saved progress.
		receipt_note = UiTheme.label("", 13, UiTheme.GOLD, true)
		receipt_note.name = "ExpeditionReceipt"
		receipt_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		receipt_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(receipt_note)
		list_button = UiTheme.button(OdLocale.text("Đợt tiếp theo" if shown.outcome == "won" else "Thử lại đợt này"), func() -> void: list_pressed.emit(), Vector2(64, 52))
		list_button.name = "ExpeditionContinue"
		list_button.disabled = true
		list_button.accessibility_name = list_button.text
		list_button.tooltip_text = list_button.text
		UiTheme.decorate(list_button, "sword", 22)
		UiTheme.set_gold(list_button, true)
		column.add_child(list_button)
	else:
		list_button = home_button

	stats_actions = HBoxContainer.new()
	stats_actions.add_theme_constant_override("separation", 6)
	replay_button = UiTheme.button(OdLocale.text("Đánh lại"), func() -> void: replay_pressed.emit(), Vector2(64, 52))
	formation_button = UiTheme.button(OdLocale.text("Đổi đội hình"), func() -> void: formation_pressed.emit(), Vector2(64, 52))
	for node: Button in [formation_button, replay_button]:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		node.accessibility_name = node.text
		node.tooltip_text = node.text
		if node == formation_button and _loss_actions != null:
			_loss_actions.add_child(node)
		else:
			stats_actions.add_child(node)
	formation_button.add_theme_font_size_override("font_size", 13)
	UiTheme.decorate(replay_button, "sword", 16)
	UiTheme.decorate(formation_button, "team", 16)
	if _loss_actions != null:
		_lead(formation_button)
	column.add_child(stats_actions)
	set_stats_open(false)


func _toggle_stats() -> void:
	set_stats_open(not stats_scroll.visible)


func set_stats_open(value: bool) -> void:
	stats_scroll.visible = value
	stats_actions.visible = value and not _expedition
	if learning_label != null:
		learning_label.visible = not value
	if list_button != home_button and not _expedition:
		list_button.visible = value or _direct_receipt
		receipt_note.visible = not value and not _direct_receipt
	stats_button.text = OdLocale.text("Thu gọn" if value else "Thống kê")
	stats_button.accessibility_name = stats_button.text
	stats_button.tooltip_text = stats_button.text
	UiTheme.decorate(stats_button, "back" if value else "log", 22)


func set_expedition_status(status: String, can_continue: bool) -> void:
	if not _expedition:
		return
	receipt_note.text = status
	receipt_note.accessibility_name = status
	receipt_note.add_theme_color_override("font_color", UiTheme.GOLD if can_continue and shown.outcome == "won" else UiTheme.MUTED)
	list_button.disabled = not can_continue
	UiTheme.set_gold(list_button, can_continue)


## Thắng và còn màn mở: đi tiếp là việc chính, khỏi vòng qua sân.
func show_next() -> void:
	if next_button != null or _expedition or _loss_actions != null:
		return
	next_button = UiTheme.button(OdLocale.text("Màn tiếp"), func() -> void: next_pressed.emit(), Vector2(64, 52))
	next_button.name = "NextStage"
	next_button.accessibility_name = next_button.text
	next_button.tooltip_text = next_button.text
	UiTheme.decorate(next_button, "sword", 22)
	_column.add_child(next_button)
	_column.move_child(next_button, _choices.get_index())
	UiTheme.set_gold(home_button, false)
	lead_button = next_button
	UiTheme.set_gold(next_button, true)


## Keep the reason and verified recommendation visible on the result.
func show_hint(text: String, action: String) -> void:
	reason_label.visible = true
	hint_label = UiTheme.label(text + ".", 14, UiTheme.HP, true)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.custom_minimum_size = Vector2(300, 0)
	hint_button = UiTheme.button(action, func() -> void: hint_pressed.emit(), Vector2(64, 52))
	_hint_slot.add_child(hint_label)
	if _loss_actions != null:
		hint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hint_button.add_theme_font_size_override("font_size", 13)
		_loss_actions.add_child(hint_button)
		_lead(hint_button)
	else:
		_hint_slot.add_child(hint_button)


## Mỗi lúc chỉ một nút thao tác thua được tô nổi.
func _lead(node: Button) -> void:
	if lead_button != home_button:
		UiTheme.set_gold(lead_button, false)
	lead_button = node
	UiTheme.set_gold(node, true)


## A bounded no-win solver result is not proof the fight is impossible.
func show_recovery() -> void:
	if _loss_actions == null or recovery_button != null or hint_button != null:
		return
	recovery_label = UiTheme.label(OdLocale.text("Chưa tìm thấy cách thắng trong các cách đã thử."), 14, UiTheme.MUTED, true)
	recovery_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recovery_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recovery_label.custom_minimum_size = Vector2(280, 0)
	_hint_slot.add_child(recovery_label)
	recovery_button = UiTheme.button(OdLocale.text("Chuẩn bị"), func() -> void: recovery_pressed.emit(), Vector2(64, 52))
	recovery_button.name = "RecoveryPrepare"
	recovery_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recovery_button.add_theme_font_size_override("font_size", 13)
	recovery_button.accessibility_name = recovery_button.text
	recovery_button.tooltip_text = recovery_button.text
	UiTheme.decorate(recovery_button, "bag", 16)
	_loss_actions.add_child(recovery_button)
	_lead(recovery_button)
