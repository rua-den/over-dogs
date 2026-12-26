extends RefCounted
## Presentation-only translation of five existing authored lessons. No solver or new rules.
const UiTheme := preload("res://ui/ui_theme.gd")
const Texts := preload("res://ui/battle_fx/texts.gd")
const SkillArt := preload("res://ui/screens/dog_skill_art.gd")
const FoePreview := preload("res://ui/screens/foe_preview.gd")
const SpriteDb := preload("res://ui/sprite_db.gd")

const RULES := {
	6: {"tip": "Thua thì đổi chỗ trước, chưa cần nâng cấp.", "goal": "eliminate", "foe": "qua", "tag": "crow", "other": "wisp", "role": "sua", "icon": "bark"},
	8: {"tip": "Cún đỡ đòn giữ cọc giữa, hai cún khác giữ hai bên.", "goal": "hold", "icon": "guard"},
	9: {"tip": "Che cún sủa xa để chúng kịp hạ quạ.", "goal": "eliminate", "foe": "qua", "tag": "crow", "role": "sua", "icon": "bark"},
	10: {"tip": "Hộ Vệ lấy đà rồi quét ngang. Đừng đứng sát nhau.", "goal": "eliminate", "foe": "ho-ve", "tag": "boss", "icon": "team"},
	11: {"tip": "Cóc trâu máu. Cún cắn đánh cóc đau hơn.", "goal": "eliminate", "foe": "coc", "tag": "toad", "role": "can", "icon": "nip"},
}

## Require the real authored tip, objective and relevant encounter foes. If content is
## rewritten, retain the original unadorned UI rather than advertise a stale matchup.
static func describe(n: int, encounter: Dictionary = {}) -> Dictionary:
	if not RULES.has(n):
		return {}
	var rule: Dictionary = RULES[n]
	var raw := GameData.stage(n)
	if raw.get("tip", "") != rule.tip or raw.get("goal", "") != rule.goal:
		return {}
	var e := Progression.stage_for_battle(n) if encounter.is_empty() else encounter
	if e.get("id") != n or e.get("mode", "") != "" or e.get("goal") != rule.goal:
		return {}
	if n == 8:
		return rule if DogBattle.STAKE_CELLS == [10, 12, 14] else {}
	if rule.has("role") and DogBattle.COUNTER_PM <= 1000:
		return {}
	if n == 10:
		# Special casters do not use the ordinary boss sweep branch.
		for key: String in ["net_charge_actor", "cable_charge_actor", "gust_actor", "mirror_actor", "magnet_actor", "split_actor"]:
			if e.has(key):
				return {}
	var found := 0
	var tags := {}
	for foe: Dictionary in e.get("foes", []):
		tags[foe.get("tag", "")] = true
		if foe.get("id") == rule.foe and foe.get("tag") == rule.tag:
			if n != 10 or foe.get("pattern") == "boss":
				found += 1
	if found < (2 if n == 11 else 1) or (rule.has("other") and not tags.has(rule.other)):
		return {}
	return rule


## A real current assignment can have zero, one or multiple center pups (team size 1..5).
static func center_assignments(sim: DogBattle) -> Array[DogUnit]:
	var assigned: Array[DogUnit] = []
	if sim != null:
		for unit: DogUnit in sim.units:
			if not unit.is_foe and unit.stake == DogBattle.STAKE_CELLS[1]:
				assigned.append(unit)
	return assigned


static func message(n: int, sim: DogBattle = null) -> String:
	match n:
		6:
			return OdLocale.text("Sủa xa khắc quạ/lửa ma")
		8:
			if sim == null:
				return OdLocale.text("Cọc giữa · Đỡ đòn")
			var assigned := center_assignments(sim)
			if assigned.is_empty():
				return OdLocale.text("Cọc giữa: chưa có cún nhận")
			return OdLocale.text("Cọc giữa (%d)", assigned.size())
		9:
			return OdLocale.text("Sủa xa khắc quạ")
		10:
			return OdLocale.text("Quét lan cún ở 4 ô kề mục tiêu")
		11:
			return OdLocale.text("Cắn khắc cóc")
	return ""


static func _icon(texture: Texture2D) -> TextureRect:
	var view := TextureRect.new()
	view.texture = texture
	view.custom_minimum_size = Vector2(24, 24)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view


## Optional foe portrait reuses exactly the existing atlas preview. First battle frame
## can use the role icon only while art is pending; never block the threaded preload.
static func make(n: int, sim: DogBattle = null, portrait: bool = true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "TacticalCue"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)
	var rule := describe(n, sim.stage if sim != null else {})
	if rule.is_empty():
		row.hide()
		return row
	if n == 8:
		row.add_child(_icon(UiTheme.icon("flag")))
		# These are the current assignees, never a fixed tank or a guessed portrait.
		for unit: DogUnit in center_assignments(sim):
			var path := "res://assets/portraits/%s.webp" % unit.art
			if ResourceLoader.exists(path):
				var face := _icon(load(path))
				face.name = "AssignedPup%d" % unit.id
				row.add_child(face)
	elif portrait and rule.has("foe"):
		var foe := GameData.foe(rule.foe)
		if SpriteDb.is_ready(String(foe.art)):
			row.add_child(FoePreview.make(foe.art, 28))
	if n != 8 or sim == null:
		var texture: Texture2D = SkillArt.BY_KIND.get(rule.icon, UiTheme.icon("team"))
		row.add_child(_icon(texture))
	var label := UiTheme.label(message(n, sim), 13, UiTheme.PRIMARY, true)
	label.name = "TacticalCueText"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	row.tooltip_text = label.text + " · " + OdLocale.text(rule.tip)
	if rule.has("role"):
		@warning_ignore("integer_division")
		var bonus := (DogBattle.COUNTER_PM - 1000) / 10
		# Visible copy is qualitative; exact bonus is explicitly pre-modifier, not final HP.
		row.tooltip_text += " · " + OdLocale.text("Khắc chế +%d%% trước các hệ số sát thương khác.", bonus)
	elif n == 8 and sim != null:
		var people: Array[String] = []
		for unit: DogUnit in center_assignments(sim):
			people.append(unit.name + " · " + OdLocale.text(Texts.ROLES.get(unit.role, "")))
		if not people.is_empty():
			row.tooltip_text += " · " + "; ".join(people)
	row.accessibility_name = row.tooltip_text
	return row
