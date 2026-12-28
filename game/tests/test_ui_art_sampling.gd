extends SceneTree
## Native texture import resolution and alpha-bounded foe thumbnail contract.
const FoePreview := preload("res://ui/screens/foe_preview.gd")
const YardItem := preload("res://ui/screens/yard_item.gd")
const Map := preload("res://ui/screens/map.gd")
const DogView := preload("res://ui/screens/dog_view.gd")
const SpriteDb := preload("res://ui/sprite_db.gd")
const QUALIFIED_CROPS := {
	"doi-kho": Rect2(24,70,81,50),
	"oc-buou": Rect2(34,59,63,65),
	"ran-nuoc": Rect2(38,44,53,76),
	"chau-chau": Rect2(30,58,68,61),
	"cua-dong": Rect2(13,72,102,47),
	"cua-san-ho": Rect2(15,71,97,48),
}
var n := 0
var bad := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, detail: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL ", detail)

func run() -> void:
	for key: String in ["rice","stone","chest","camera","clock","heart","shield"]:
		var tex: Texture2D = load("res://ui/icons/%s.svg" % key)
		ck(tex.get_width() >= 96 and tex.get_height() >= 96, key + " oversampled rendered SVG")
	ck(Map.FLAG_ICON.resource_path == "res://ui/icons/flag.svg", "map custom draw retains correct original flag resource")
	for kind: String in ["chest","photo","bowl","quest","clock"]:
		ck(YardItem.ITEM_ART.get(kind) is Texture2D, kind + " retained canonical texture")
	for art: String in FoePreview.BOUNDS:
		var plate := FoePreview.make(art)
		var rect := plate.get_child(0) as TextureRect
		var crop := rect.texture as AtlasTexture
		var source: Dictionary = SpriteDb.get_art(art).idle
		var frame: Image = source.texture.get_image().get_region(Rect2i(0, 0, source.cell, source.cell))
		if art in QUALIFIED_CROPS:
			# Only the explicitly qualified v001 atlases use a meaningful alpha threshold.
			# Preserve the source bytes; no pixel with A>=32 may be clipped.
			# Compute the exact tight bbox independently of prechosen BOUNDS.
			var lo := Vector2i(128,128)
			var hi := Vector2i.ZERO
			for y:int in frame.get_height():
				for x:int in frame.get_width():
					if frame.get_pixel(x,y).a8 >= 32:
						lo=Vector2i(mini(lo.x,x),mini(lo.y,y))
						hi=Vector2i(maxi(hi.x,x+1),maxi(hi.y,y+1))
			ck(crop.atlas == source.texture and crop.region == Rect2(Rect2i(lo,hi-lo)) and crop.region == QUALIFIED_CROPS[art], art + " exact A>=32 authored silhouette; faint specks only outside crop")
		else:
			ck(crop.atlas == source.texture and crop.region == Rect2(frame.get_used_rect()), art + " tight original alpha silhouette")
		ck(plate.custom_minimum_size == Vector2(40,40) and crop.filter_clip, art + " bounded thumbnail")
		plate.free()
	var view := DogView.make("milo", 140)
	ck(view.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "yard portrait body/wear layers keep pixel-art sampling")
	view.free()
	for path: String in ["res://assets/bg/san-nha.png","res://assets/bg/map-2.webp","res://assets/gear/icon/blue-band.webp","res://ui/icons/void_skills/hp.png"]:
		var tex: Texture2D = load(path)
		ck(tex.get_image().has_mipmaps(), path + " native mipmap chain")
	print("PASS" if bad == 0 else "FAIL", " art sampling: ", n-bad, "/", n)
	quit(int(bad != 0))
