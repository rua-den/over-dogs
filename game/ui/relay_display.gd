extends RefCounted
## Relay presentation only. Positions and credit always come from the encounter/simulation.
const UiTheme := preload("res://ui/ui_theme.gd")
const BAG := preload("res://ui/icons/bag.svg")
const FLAG := preload("res://ui/icons/flag.svg")
const CHECK := preload("res://ui/icons/check.svg")

static func tr2(vi: String, en: String) -> String:
	return en if OdLocale.language == "en" else vi

static func progress(done: int, total: int) -> String:
	return tr2("Đèn %d/%d", "Lamps %d/%d") % [done, total]

static func tip(mission: int, fallback: String) -> String:
	if OdLocale.language != "en":
		return fallback
	return {79: "The nest is quiet. The pack lights the lamps for the first mail run.", 80: "The dog on the mailbag follows the two lamps in order.", 81: "Two bridge lanes are blocked. Keep a path clear for your carrier.", 82: "Reach all three lamps. Your carrier must finish safely."}.get(mission, fallback)

static func stage_title(id: int, source: String) -> String:
	return {79: "Village Post", 80: "First Delivery", 81: "Bamboo Bridge", 82: "Last Lamp"}.get(id, source) if OdLocale.language == "en" else source

static func result(summary: Dictionary) -> String:
	var relay: Dictionary = summary.get("relay", {})
	var why: String = {"relay_delivered": tr2("Đã giao thư.", "Mail delivered."), "relay_carrier_ko": tr2("Cún mang thư đã gục.", "The carrier fell."), "timeout": tr2("Hết giờ giao thư.", "Delivery timed out.")}.get(summary.get("reason", ""), "")
	return "%s %s" % [why, progress(int(relay.get("visited", 0)), int(relay.get("total", 0)))]

static func draw_board(node: Control, sim: DogBattle, origin: Vector2, side: float, fight: bool) -> void:
	var dims := Vector2.ONE * side
	var start := int(sim.stage.relay.start)
	if not fight:
		var area := Rect2(origin + Vector2(start % 5, floori(float(start) / 5)) * side, dims).grow(-3)
		var points := [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
		for i: int in 4:
			node.draw_dashed_line(points[i], points[(i + 1) % 4], Color("#173132"), 3.5, 5, true, true)
			node.draw_dashed_line(points[i], points[(i + 1) % 4], UiTheme.GOLD, 1.5, 5, true, true)
		if sim.relay_carrier < 0:
			var size := Vector2.ONE * clampf(side * .47, 21., 35.)
			node.draw_texture_rect(BAG, Rect2(area.get_center()-size/2.,size),false)
	var route: Array = sim.stage.relay.waypoints
	for i: int in route.size():
		var cell := int(route[i])
		var at := origin + Vector2(cell % 5, floori(float(cell) / 5)) * side
		var current := i == sim.relay_next
		var done := i < sim.relay_next
		var r := clampf(side * (.18 if current else .125), 5., 12.)
		var center := at + Vector2(side - r - 2., side*.45)
		node.draw_circle(center, r, Color("#142b31") if current or done else Color("#324b50c9"), true, -1., true)
		node.draw_arc(center, r-.5, 0., TAU, 20, UiTheme.GOLD if current else UiTheme.INK, 1.5 if current else 1., true)
		if done:
			node.draw_texture_rect(CHECK, Rect2(center-Vector2.ONE*(r-1.), Vector2.ONE*(r-1.)*2.), false)
		elif current:
			var f := ThemeDB.fallback_font
			var fs := maxi(9,roundi(r*1.6))
			node.draw_string(f,center+Vector2(-r,(f.get_ascent(fs)-f.get_descent(fs))/2.),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,2*r,fs,Color.WHITE)
		else:
			node.draw_circle(center,r*.31,UiTheme.INK)

static func carrier_geometry(side: float, face: String) -> Rect2:
	# One circular ally marker with a mail pictogram, docked to the rim opposite the muzzle.
	var diameter := clampf(side * .16, 8., 16.)
	return Rect2(side - diameter - 1. if face == "left" else 1., 1., diameter, diameter)


static func carrier_badge(node: Control, side: float, face: String, alpha: float) -> void:
	var box := carrier_geometry(side, face)
	var r := box.size.x * .5
	node.draw_circle(box.get_center(), r, Color(UiTheme.ALLY,alpha), true,-1.,true)
	node.draw_texture_rect(BAG, box.grow(-.5), false, Color(1,1,1,alpha))
	node.draw_arc(box.get_center(), r-.5, 0.,TAU,16,Color("#113c43",alpha),1.,true)
