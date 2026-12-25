extends SceneTree
const ThemeKit := preload("res://ui/ui_theme.gd")
const GearButton := preload("res://ui/screens/gear_button.gd")
const YardItem := preload("res://ui/screens/yard_item.gd")
const Map := preload("res://ui/screens/map.gd")
const SkillArt := preload("res://ui/screens/dog_skill_art.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func run() -> void:
	var record: JSON = load("res://data/ui-icon-art-v2.json")
	ck(record.data.icons.size() == 45, "45 replaced original images")
	for entry: Dictionary in record.data.icons:
		var path: String = entry.path
		ck(entry.old != entry.new and FileAccess.get_sha256(path) == entry.new, path + " exact changed source bytes")
		var texture: Texture2D = load(path)
		ck(texture != null and texture.get_width() == 96 and texture.get_height() == 96, path + " native high-density square import")
		var thumb := texture.get_image()
		thumb.resize(24,24,Image.INTERPOLATE_LANCZOS)
		var visible_count := 0
		var shades := {}
		for y: int in 24:
			for x: int in 24:
				var c := thumb.get_pixel(x,y)
				if c.a >= .8:
					visible_count+=1
					if c.s >= .2 and c.v >= .4:
						var hue_bucket := int(c.h * 12.0)
						shades[hue_bucket] = int(shades.get(hue_bucket,0))+1
		ck(visible_count >= 100, path + " substantial silhouette even at 24px")
		ck(not shades.is_empty(), path + " chromatic fill (not line-only mono)")
	var host := Control.new()
	host.theme = ThemeKit.make()
	root.add_child(host)
	for key: String in ThemeKit.COMPACT_ICONS:
		var b := ThemeKit.button("", func() -> void: pass)
		host.add_child(b)
		ThemeKit.icon_only(b,key,key,28)
		ck(b.icon == ThemeKit.icon(key) and b.get_theme_constant("icon_max_width") == 22 and b.custom_minimum_size.y >= 52 and b.accessibility_name == key and b.text.is_empty(), key + " old semantic control uses new art")
		ThemeKit.set_gold(b,true)
		ck(not b.has_theme_color_override("icon_normal_color") and b.has_theme_color_override("icon_disabled_color"), key + " preserves actual color selected; disabled dimmed")
	var gear := GearButton.new()
	host.add_child(gear)
	ck(gear.icon == ThemeKit.icon("gear") and gear.custom_minimum_size == Vector2(52,52), "real Home settings glyph")
	for pair: Array in [["photo","camera"],["chest","chest"],["bowl","rice"],["quest","flag"],["clock","clock"]]:
		ck(YardItem.ITEM_ART[pair[0]] == ThemeKit.icon(pair[1]), pair[0] + " real retained yard illustration")
	ck(Map.FLAG_ICON == ThemeKit.icon("flag"), "real route flag retained")
	ck(SkillArt.LOCK == ThemeKit.icon("lock"), "rank milestones use the same generic locked state art")
	host.free()
	print("PASS " if failures == 0 else "FAIL ", "illustrated icon art: ",checks-failures,"/",checks)
	quit(int(failures != 0))
