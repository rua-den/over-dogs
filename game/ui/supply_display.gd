extends RefCounted
## Ordered presentation replica. Only the simulator determines supplies/turns.
const INK := Color("#142a31")
const FULL := Color("#f5d88d")
const EDGE := Color("#74e2cb")
const WARNING := Color("#ffc35d")
const EMPTY := Color("#c2c7c0")
const EFFECTS := ["supply_warn", "supply_cancel", "supply_steal"]
var intact: Dictionary = {}
var pending: Dictionary = {}
var raiders: Array[int] = []
var required := 2
var serial := 0
var last_kind := ""
var fault := ""


static func tr2(vi: String, en: String) -> String:
	return en if OdLocale.language == "en" else vi


static func active(stage: Dictionary) -> bool:
	return stage.get("goal", "") == "supply_guard"


func setup(sim: DogBattle) -> void:
	intact.clear()
	pending.clear()
	raiders.clear()
	required = 2
	serial = 0
	last_kind = ""
	fault = ""
	if not active(sim.stage): return
	for cell: int in sim.stage.supply.cells: intact[cell] = true
	raiders.assign(sim.supply_raider_ids)
	required = int(sim.stage.supply.keep_min)


func apply(effect: Dictionary) -> void:
	var kind := String(effect.kind)
	var id := int(effect.unit)
	var cell := int(effect.from)
	if kind not in EFFECTS or id not in raiders or not intact.has(cell):
		fault = "supply effect outside displayed scope"
		return
	if kind == "supply_warn":
		if not intact[cell] or pending.has(id):
			fault = "unexpected displayed supply warning"
			return
		pending[id] = cell
	else:
		if pending.get(id,-1) != cell or (kind=="supply_steal" and not intact[cell]):
			fault = "supply effect has no matching displayed warning"
			return
		pending.erase(id)
		if kind == "supply_steal": intact[cell] = false
	last_kind = kind
	serial += 1


func mismatch(sim: DogBattle) -> String:
	if not fault.is_empty(): return fault
	if active(sim.stage) and (intact != sim.supply_intact or pending != sim.supply_pending or raiders != sim.supply_raider_ids):
		return "displayed supply state differs after queue drain"
	return ""


func count() -> int:
	return intact.values().count(true)


func threatened(cell: int) -> bool:
	return pending.values().has(cell)


func status(tick: int, max_ticks: int) -> String:
	return tr2("Kho %d/%d · Cần %d  ·  %d/%ds", "Stores %d/%d · Need %d  ·  %d/%ds") % [count(), intact.size(), required, floori(tick*DogBattle.TICK_MS/1000.0), roundi(max_ticks*DogBattle.TICK_MS/1000.0)]


static func goal_text() -> String:
	return tr2("Giữ ít nhất 2/3 thùng và đuổi hết quái.", "Keep 2 of 3 stores and clear all foes.")


static func teaching() -> String:
	return tr2("Giữ 2/3 thùng, đuổi hết quái. Cún sát cạnh chuột sẽ ngắt lượt lấy.", "Keep 2 of 3 stores; clear foes. A dog next to a thief stops its theft.")


static func adjacency() -> String:
	return tr2("Cún đứng kề theo hàng hoặc cột sẽ ngắt lượt lấy (không tính chéo).", "A dog beside the thief stops theft; diagonals do not count.")


static func receipt(kind: String) -> String:
	match kind:
		"supply_warn": return tr2("Chuột đã nhắm một thùng!", "A thief has targeted a store!")
		"supply_cancel": return tr2("Đã ngắt lượt lấy.", "The theft was interrupted.")
		"supply_steal": return tr2("Mất một thùng.", "A store was taken.")
	return goal_text()


static func result_line(summary: Dictionary, sim: DogBattle) -> String:
	var v: Dictionary = summary.get("supply", {})
	var n := int(v.get("intact",0))
	var total := sim.supply_intact.size()
	var line := ""
	match String(summary.get("reason","")):
		"supplies_secured": line = tr2("Giữ được %d/%d thùng. Đã đuổi hết quái.", "Kept %d/%d stores. All foes cleared.") % [n,total]
		"supplies_lost": line = tr2("Chỉ còn %d/%d thùng. Thử chia đàn canh hai lối.", "Only %d/%d stores left. Try guarding both paths.") % [n,total]
		"allies_ko": line = tr2("Đàn đã gục; còn %d/%d thùng.", "The pack fell; %d/%d stores remain.") % [n,total]
		"timeout":
			var foes := 0
			for u: DogUnit in sim.units:
				if u.is_foe and u.hp>0: foes+=1
			line = tr2("Hết giờ: còn %d quái, giữ %d/%d thùng.", "Time ran out: %d foes left, %d/%d stores.") % [foes,n,total]
		_: line = tr2("Còn %d/%d thùng.", "%d/%d stores remain.") % [n,total]
	# Only use lane labels for the actual canonical C15 crate layout.
	if sim.stage.supply.cells == [20,24,27]:
		var lanes: Array[String] = []
		for cell: int in v.get("stolen_cells",[]):
			lanes.append({20:tr2("trái","left"),24:tr2("phải","right"),27:tr2("giữa","center")}[cell])
		if not lanes.is_empty():
			line += "\n"+tr2("Mất kho %s.","Lost %s stores.") % " + ".join(lanes)
	return line


## One silhouette: lid / sack crate. No gold loot lock, no rune, no new raster.
static func crate(canvas: CanvasItem, at: Vector2, r: float, state: int) -> void:
	var w := maxf(1.45,r*.12)
	var rim := EMPTY if state==0 else (WARNING if state==2 else EDGE)
	var box := Rect2(at-Vector2(r,r*.72),Vector2(r*2,r*1.44))
	canvas.draw_rect(box.grow(w),INK)
	canvas.draw_rect(box,Color("#33484a") if state==0 else FULL)
	canvas.draw_rect(box,rim,false,w)
	var top := at+Vector2(0,-r*.50)
	canvas.draw_line(top-Vector2(r*.87,0),top+Vector2(r*.87,0),INK,w,true)
	if state==0:
		canvas.draw_line(at-Vector2(r*.55,r*.33),at+Vector2(r*.55,r*.45),rim,w+1.,true)
		canvas.draw_line(at+Vector2(-r*.55,r*.45),at+Vector2(r*.55,-r*.33),rim,w+1.,true)
	else:
		canvas.draw_line(at+Vector2(-r*.37,-r*.48),at+Vector2(-r*.37,r*.64),INK,w,true)
		canvas.draw_line(at+Vector2(r*.37,-r*.48),at+Vector2(r*.37,r*.64),INK,w,true)


static func badge(canvas: CanvasItem, at: Vector2, r: float, warned: bool) -> void:
	if warned:
		canvas.draw_circle(at,r+1.,INK,true,-1.,true)
		canvas.draw_circle(at,r,WARNING,true,-1.,true)
		canvas.draw_line(at+Vector2(0,-r*.58),at+Vector2(0,r*.1),INK,maxf(1.5,r*.27),true)
		canvas.draw_circle(at+Vector2(0,r*.49),maxf(1.,r*.14),INK)
	else:
		# Mini closed crate denotes a designated thief, not a current warning.
		crate(canvas,at,r*.86,1)


func draw_header(canvas: Control) -> void:
	var i := 0
	var r := minf(6.5, canvas.size.y*.35)
	for cell: int in intact:
		crate(canvas,Vector2(8+i*17,canvas.size.y*.5),r,0 if not intact[cell] else (2 if threatened(cell) else 1))
		i+=1


func draw_field(canvas: CanvasItem, origin: Vector2, side: float, tokens: Array, suggested: bool) -> void:
	for cell: int in intact:
		var center := origin+Vector2(cell%5+.5, floori(cell/5.0)+.50)*side
		var state := 0 if not intact[cell] else (2 if threatened(cell) else 1)
		crate(canvas,center,clampf(side*.26,6.,19.),state)
		if state==2:
			badge(canvas,center+Vector2(side*.30,-side*.31),clampf(side*.13,4.,8.),true)
	for id: int in raiders:
		if id < 0 or id>=tokens.size() or tokens[id].shown_hp<=0: continue
		var token: Control = tokens[id]
		badge(canvas,token.position+Vector2(side*.84,side*.17),clampf(side*.13,4.5,8.),pending.has(id))
	if suggested:
		var box := Rect2(origin+Vector2(4.,3.)*side,Vector2.ONE*side).grow(-4.)
		var points := PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y),box.position])
		for i: int in 4:
			canvas.draw_dashed_line(points[i],points[i+1],INK,3.1,5.,true,true)
			canvas.draw_dashed_line(points[i],points[i+1],EDGE,1.4,5.,true,true)
		var p := box.end-Vector2(side*.17,side*.25)
		var r := clampf(side*.13,4.5,8.)
		var shield := PackedVector2Array([p+Vector2(-r,-r),p+Vector2(r,-r),p+Vector2(r,r*.25),p+Vector2(0,r),p+Vector2(-r,r*.25)])
		canvas.draw_colored_polygon(shield,INK)
		shield.append(shield[0])
		canvas.draw_polyline(shield,EDGE,1.5,true)
