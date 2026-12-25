extends SceneTree
## Shape actual skill previews (Mực uses mathematical minus, not a hyphen).
## Assert glyphs came from packaged faces instead of relying on native OS fonts.
const ThemeKit := preload("res://ui/ui_theme.gd")
var total := 0
var failed := 0

func ck(ok: bool, label: String) -> void:
	total += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)

func audit(value: String, face: Font, context: String) -> void:
	var ts := TextServerManager.get_primary_interface()
	var allowed: Array[RID] = face.get_rids()
	for rid: RID in allowed:
		ts.font_set_allow_system_fallback(rid, false)
	var line := ts.create_shaped_text()
	ck(ts.shaped_text_add_string(line, value, allowed, 18) and ts.shaped_text_shape(line), context + " shapes")
	for glyph: Dictionary in ts.shaped_text_get_glyphs(line):
		ck(glyph.index > 0 and glyph.font_rid in allowed, context + " real glyph: " + str(glyph.start))
		if value.unicode_at(glyph.start) == 0x2212:
			ck(glyph.font_rid == allowed.back(), context + " minus uses our bundled mark")
	ts.free_rid(line)

func _initialize() -> void:
	OdLocale.preference_path = "user://shaped-ui-%d.cfg" % OS.get_process_id()
	for lang: String in ["vi","en"]:
		ck(OdLocale.change(lang)==OK, "test locale " + lang)
		for face: Font in [ThemeKit.REGULAR,ThemeKit.BOLD]:
			audit("✓ ○ ● ▲ ▼ ★ ☆ → − ± ×",face,lang+" status symbols")
			for dog: Dictionary in GameData.dogs():
				var unit := Progression.build_unit(dog.id,{"level":1,"star":1,"gear":{}},{},[dog.id])
				var preview := DogBattle.skill_preview(unit)
				if dog.id == "muc":
					ck(preview.contains("−45% ATB"), lang+" Mực still reduces 45% ATB")
				if dog.id == "may":
					ck(preview.contains("+55% ATB"), lang+" Mây still adds 55% ATB")
				audit(preview,face,lang+" "+dog.id)
	DirAccess.remove_absolute(OdLocale.preference_path)
	print("PASS " if failed == 0 else "FAIL ", "UI signed text shaping: ",total-failed,"/",total)
	quit(1 if failed else 0)
