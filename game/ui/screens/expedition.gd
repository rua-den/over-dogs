extends "res://ui/screens/screen.gd"
## Preview of the Player's current deterministic encounter. Never grants loot,
## advances a wave or writes a new campaign/expedition receipt.
const FoePreview := preload("res://ui/screens/foe_preview.gd")
const Board := preload("res://ui/board.gd")
const BIOMES := {"village": ["Xóm nhỏ", "Village"], "marsh": ["Bờ mương", "Marsh"], "waystation": ["Bưu trạm", "Waystation"]}
var seed_label: Label
var wave_label: Label
var cleared_label: Label
var difficulty_label: Label
var reward_label: Label
var status_label: Label
var encounter: Dictionary


func build() -> void:
	frame(OdLocale.text("Viễn chinh"), true)
	var progress: Dictionary = player.expedition_progress()
	encounter = player.expedition_stage()
	var header := card(body, UiTheme.PRIMARY)
	header.add_child(wrapped(OdLocale.text("Viễn chinh vô tận"), 20, UiTheme.INK, true))
	header.add_child(wrapped(OdLocale.text("Vượt từng đợt bằng đàn của bạn. Thua không mất cơm; về sân nâng cấp rồi thử lại."), 14, UiTheme.MUTED))
	seed_label = wrapped("%s: %s" % [OdLocale.text("Mã hành trình"), str(progress.get("seed", ""))], 14, UiTheme.MUTED)
	seed_label.name = "ExpeditionSeed"
	header.add_child(seed_label)
	var stats := row(header, 8)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(left)
	left.add_child(wrapped(OdLocale.text("Đã vượt"), 14, UiTheme.MUTED))
	cleared_label = wrapped(str(progress.get("cleared", 0)), 22, UiTheme.GOLD, true)
	cleared_label.name = "ExpeditionCleared"
	left.add_child(cleared_label)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(right)
	right.add_child(wrapped(OdLocale.text("Đợt tiếp theo"), 14, UiTheme.MUTED))
	wave_label = wrapped(str(encounter.get("wave", "—")), 22, UiTheme.PRIMARY, true)
	wave_label.name = "ExpeditionWave"
	right.add_child(wave_label)

	primary("", func() -> void: app.open_expedition())
	primary_button.name = "ExpeditionStart"
	primary_button.add_theme_font_size_override("font_size", 16)
	UiTheme.decorate(primary_button, "sword")
	primary_button.disabled = encounter.is_empty() or app.unsaved != "" or player.expedition_squad().is_empty()
	UiTheme.set_gold(primary_button, not primary_button.disabled)
	if encounter.is_empty():
		primary_button.text = OdLocale.text("Viễn chinh")
		body.add_child(wrapped(OdLocale.text("Chưa có trận viễn chinh để bắt đầu."), 15, UiTheme.MUTED, true))
		return
	var wave: int = int(encounter.wave)
	primary_button.text = OdLocale.text("Bắt đầu đợt %d" if int(progress.get("cleared", 0)) == 0 else "Tiếp tục đợt %d", wave)
	primary_button.accessibility_name = primary_button.text
	primary_button.tooltip_text = primary_button.text

	# Keep the current wave and first-clear quote above the fold on 320px.
	# The foe list can scroll on late 6-foe waves without hiding the CTA.
	var payout := card(body, UiTheme.GOLD)
	var reward: Dictionary = Expedition.reward(wave)
	var gains := row(payout, 6)
	reward_label = wrapped(OdLocale.text("Thưởng lần đầu"), 14, UiTheme.GOLD, true)
	reward_label.name = "ExpeditionReward"
	reward_label.accessibility_name = OdLocale.text("Cơm %s · Đá %s", [Player.group(int(reward.get("rice", 0))), Player.group(int(reward.get("stone", 0)))])
	gains.add_child(reward_label)
	_add_currency(gains, "rice", int(reward.get("rice", 0)))
	_add_currency(gains, "stone", int(reward.get("stone", 0)))

	var detail := card(body)
	var terrain := row(detail, 9)
	var arena := TextureRect.new()
	arena.name = "ExpeditionArena"
	arena.texture = Board.background_for(int(encounter.get("arena_stage", 0)))
	arena.custom_minimum_size = Vector2(78, 48)
	arena.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arena.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arena.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	terrain.add_child(arena)
	var terrain_info := VBoxContainer.new()
	terrain_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terrain_info.add_theme_constant_override("separation", 1)
	terrain.add_child(terrain_info)
	var biome: Array = BIOMES.get(encounter.get("biome", ""), [])
	if not biome.is_empty():
		terrain_info.add_child(wrapped(String(biome[1 if OdLocale.language == "en" else 0]), 16, UiTheme.INK, true))
	difficulty_label = wrapped(OdLocale.text("Mỗi quái ×%.2f", float(encounter.foe_pm) / 1000.0), 16, UiTheme.GOLD, true)
	difficulty_label.name = "ExpeditionDifficulty"
	difficulty_label.tooltip_text = OdLocale.text("Hệ số sức mạnh của từng quái, không phải tổng sức cả đợt.")
	difficulty_label.accessibility_name = difficulty_label.text + ". " + difficulty_label.tooltip_text
	terrain_info.add_child(difficulty_label)
	detail.add_child(wrapped(OdLocale.text(String(encounter.get("tip", ""))), 14, UiTheme.MUTED))
	detail.add_child(wrapped(OdLocale.text("Đội địch"), 15, UiTheme.INK, true))
	var foes := GridContainer.new()
	foes.columns = 2
	foes.add_theme_constant_override("h_separation", 8)
	foes.add_theme_constant_override("v_separation", 4)
	detail.add_child(foes)
	var counts := {}
	for f: Dictionary in encounter.foes:
		counts[f.id] = int(counts.get(f.id, 0)) + 1
	for id: String in counts:
		var foe := GameData.foe(id)
		var group := row(foes, 5)
		group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var label := "%s ×%d" % [OdLocale.text(String(foe.name)), counts[id]]
		group.accessibility_name = label
		group.tooltip_text = label
		group.add_child(FoePreview.make(String(foe.art), 40))
		group.add_child(wrapped(label, 13, UiTheme.INK, true))

	if app.unsaved != "" or player.expedition_squad().is_empty():
		status_label = wrapped(OdLocale.text("Lưu hoặc tải lại trước khi tiếp tục viễn chinh." if app.unsaved != "" else "Về sân để chọn đàn đi viễn chinh."), 14, UiTheme.LOSS, true)
		body.add_child(status_label)


func _add_currency(parent: HBoxContainer, key: String, amount: int) -> void:
	var image := TextureRect.new()
	image.texture = UiTheme.icon(key)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2(24, 24)
	parent.add_child(image)
	var value := UiTheme.label("+%s" % Player.group(amount), 18, UiTheme.GOLD, true)
	value.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(value)
