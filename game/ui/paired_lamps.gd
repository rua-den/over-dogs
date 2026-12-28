extends RefCounted
## Twin lamps use the same silhouettes on the setup tile, goal plate and HUD.
## This file draws from live simulation state; it never moves a dog or awards time.
const ThemeKit := preload("res://ui/ui_theme.gd")
const INK := Color("#162930")
const RIM := [Color("#ffcf73"), Color("#8fe4d5")]

static func tr2(vi: String, en: String) -> String:
	return en if OdLocale.language == "en" else vi

static func lamp(canvas: CanvasItem, at: Vector2, r: float, index: int, lit: bool) -> void:
	var rim: Color = RIM[index]
	var fill := rim.lightened(.4) if lit else INK
	var outline := maxf(1.5, r * .19)
	var top := at - Vector2(0, r * .88)
	# A dark keyline separates both plates from the earth and from bright VFX.
	canvas.draw_line(top - Vector2(r*.37,0),top + Vector2(r*.37,0),INK,outline+2.,true)
	canvas.draw_line(top - Vector2(r*.37,0),top + Vector2(r*.37,0),rim,outline,true)
	var center := at + Vector2(0,r*.04)
	var size := r*.72
	if index == 0:
		canvas.draw_circle(center,size+1.3,INK,true,-1.,true)
		canvas.draw_circle(center,size,fill,true,-1.,true)
		canvas.draw_arc(center,size,0.,TAU,32,rim,outline,true)
	else:
		var poly := PackedVector2Array([center+Vector2.UP*size,center+Vector2.RIGHT*size,center+Vector2.DOWN*size,center+Vector2.LEFT*size])
		canvas.draw_colored_polygon(poly,fill)
		poly.append(poly[0])
		canvas.draw_polyline(poly,INK,outline+2.5,true)
		canvas.draw_polyline(poly,rim,outline,true)
	canvas.draw_circle(center,maxf(1.3,r*.2),INK if lit else rim,true,-1.,true)

static func pair_icon(canvas: CanvasItem, center: Vector2, r: float) -> void:
	canvas.draw_line(center-Vector2(r,0),center+Vector2(r,0),INK,3.3,true)
	lamp(canvas,center-Vector2(r*.83,0),r,0,true)
	lamp(canvas,center+Vector2(r*.83,0),r,1,true)

static func badge(width := 34, height := 22) -> Control:
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(width,height)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func() -> void:
		pair_icon(icon,icon.size*.5,minf(icon.size.y*.42,icon.size.x*.26)))
	return icon

static func is_garden(stage: Dictionary) -> bool:
	return stage.get("id") is int and int(stage.id)>=83 and int(stage.id)<=86 and String(stage.get("mode","")).is_empty()

static func draw_board(canvas: CanvasItem, sim: DogBattle, origin: Vector2, side: float, fight: bool) -> void:
	for i: int in 2:
		var start: int = sim.stage.paired_starts[i]
		var plate: int = sim.stage.paired_plates[i]
		var holders: Array = sim.get("paired_holders")
		var id := int(holders[i]) if i < holders.size() else -1
		var dog: DogUnit = sim.units[id] if id >= 0 and id < sim.units.size() else null
		if not fight:
			var area := Rect2(origin+Vector2(start%5,start/5)*side,Vector2.ONE*side).grow(-3.)
			var p := PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y),area.position])
			for k: int in 4:
				canvas.draw_dashed_line(p[k],p[k+1],INK,3.4,5.,true,true)
				canvas.draw_dashed_line(p[k],p[k+1],RIM[i],1.55,5.,true,true)
			lamp(canvas,area.get_center() if dog == null else area.position+area.size*Vector2(.84,.49),side*(.23 if dog == null else .15),i,dog!=null)
		var pos := origin+Vector2(plate%5,plate/5)*side
		# Right of the muzzle/body, above the HP/ATB strip.
		lamp(canvas,pos+Vector2(.83,.5)*side,clampf(side*.205,7.,16.),i,dog!=null and dog.hp>0 and dog.cell==plate)

static func clock(done: int, needed: int) -> String:
	return tr2("%s / %s giây","%s / %s s") % [ThemeKit.seconds(done*DogBattle.TICK_MS), str(roundi(needed*DogBattle.TICK_MS/1000.0))]

static func placement_tip(sim: DogBattle, squad: Array[Dictionary]) -> String:
	var owned := 0
	for u: Dictionary in squad:
		if not u.get("loaned",false): owned += 1
	if owned < 2:
		return tr2("Vào Đội để chọn hai cún của bạn.","Open Team and pick two of your own dogs.")
	if sim!=null and sim.paired_holders.size()==2:
		if sim.paired_holders[0]>=0 and sim.paired_holders[1]<0:
			return tr2("Đã có cún ở ô tròn. Chọn cún khác, rồi chạm ô thoi.","Circle is ready. Pick another dog, then tap the diamond tile.")
		if sim.paired_holders[0]<0 and sim.paired_holders[1]>=0:
			return tr2("Đã có cún ở ô thoi. Chọn cún khác, rồi chạm ô tròn.","Diamond is ready. Pick another dog, then tap the circle tile.")
	return tr2("Chạm cún, rồi chạm ô viền: một cún ở ô tròn, một ở ô thoi.","Tap a dog, then an outlined tile: one dog on the circle, one on the diamond.")

## Called only on a measured positive→zero transition, never infers the cause from the stage name.
static func reset_tip(sim: DogBattle) -> String:
	for i: int in sim.paired_holders.size():
		var id:=sim.paired_holders[i]
		if id<0 or id>=sim.units.size(): continue
		var u:=sim.units[id]
		if u.hp>0 and u.cell!=sim.stage.paired_plates[i]:
			return tr2("Cún rời đèn. Cần đứng đúng cả hai đèn để đếm lại.","A keeper left its lamp. Both must return for the timer to restart.")
	for id: int in sim.paired_holders:
		if id<0 or id>=sim.units.size(): continue
		for foe: DogUnit in sim.units:
			if foe.is_foe and foe.hp>0 and LateTerrain.distance(foe.cell,sim.units[id].cell)==1:
				return tr2("Quái áp sát đèn. Đẩy lùi nó để bắt đầu đếm lại.","A foe reached a lamp. Clear it away to restart the timer.")
	return ""

static func result_line(summary: Dictionary, sim: DogBattle=null) -> String:
	var state: Dictionary = summary.get("paired",{})
	var reason: String=summary.get("reason","")
	var why: String = {"paired_complete":tr2("Cả hai đèn đã sáng.","Both lamps are lit."),"holder_ko":tr2("Một cún giữ đèn đã gục.","A lamp keeper fell."),"timeout":tr2("Hết giờ sửa đèn.","Time ran out.")}.get(reason,"")
	if why.is_empty(): return ""
	if reason=="holder_ko" and sim!=null:
		for i: int in sim.paired_holders.size():
			var id:=sim.paired_holders[i]
			if id<0 or id>=sim.units.size() or sim.units[id].hp>0: continue
			why = tr2("Cún giữ đèn tròn đã gục.","The circle keeper fell.") if i==0 else tr2("Cún giữ đèn thoi đã gục.","The diamond keeper fell.")
			break
	var answer := "%s  %s" % [why,clock(int(state.get("ticks",0)),int(state.get("needed",20)))]
	if reason=="holder_ko": answer+="\n"+tr2("Thử xếp cún đỡ đòn gần đèn đó.","Try a defender beside that lamp.")
	elif reason=="timeout": answer+="\n"+tr2("Chừa lối để cả hai cún đến đèn.","Leave a path to both lamps.")
	return answer
