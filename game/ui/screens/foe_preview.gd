extends RefCounted
## Tight alpha bounds of the canonical first "down" pose, with a neutral backing
## for dark enemies. Same exact atlas pixels; no alternate art or combat frames.
const SpriteDb := preload("res://ui/sprite_db.gd")
const BOUNDS := {
	"rat": Rect2(38,60,52,60),
	"beetle": Rect2(29,53,71,67),
	"crow": Rect2(34,39,61,81),
	# ImageGen v001 has minute low-alpha edge specks; use its actual A>=32 silhouette.
	"doi-kho": Rect2(24,70,81,50),
	# v001 authored snail, same explicit meaningful alpha threshold.
	"oc-buou": Rect2(34,59,63,65),
	# v001 authentic legless snake. Explicit meaningful alpha threshold.
	"ran-nuoc": Rect2(38,44,53,76),
	# Dedicated grasshopper v001: tight A>=32 bounds of the first down pose.
	"chau-chau": Rect2(30,58,68,61),
	# Dedicated Cua đồng v001, exact A>=32 first down pose.
	"cua-dong": Rect2(13,72,102,47),
	# Dedicated Cua San Hô v001, exact A>=32 first down pose.
	"cua-san-ho": Rect2(15,71,97,48),
	"bog-toad": Rect2(18,52,93,68),
	"wisp": Rect2(38,37,52,83),
	"root-guardian": Rect2(7,44,115,76),
	"coc-tia": Rect2(17,45,94,75),
	"kiln-crab": Rect2(17,19,93,98),
}

static func make(art: String, side: int = 40) -> Control:
	var plate := PanelContainer.new()
	plate.name = "FoePreview"
	plate.custom_minimum_size = Vector2(side,side)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#c4b498")
	style.set_corner_radius_all(4)
	style.set_content_margin_all(3)
	plate.add_theme_stylebox_override("panel", style)
	var image := TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var clip: Dictionary = SpriteDb.get_art(art).get("idle", {})
	if not clip.is_empty():
		var tex := AtlasTexture.new()
		tex.atlas = clip.texture
		tex.region = BOUNDS.get(art, Rect2(0, 0, clip.cell, clip.cell))
		tex.filter_clip = true
		image.texture = tex
	plate.add_child(image)
	return plate
