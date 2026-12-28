extends RefCounted
## C16 route state is a presentation replica, never a simulator. Copy tick-zero
## setup/start only; consume actual actor effects in order and compare after drain.
const GATES: Array[int]=[11,13]
const PLATES: Array[int]=[15,19]
const EFFECTS := ["gate_select","gate_cancel_defer","gate_open","gate_defer","gate_close"]
const INK:=Color("#13232a")
const CREAM:=Color("#ffe5ad")
const MINT:=Color("#9de0cf")
const WOOD:=Color("#ae8150")
const AMBER:=Color("#ffcb75")
var desired := -1
var initial := -1
var authored_default := 0
var physical: Array[bool] = []
var pending := -1
var serial := 0
var last_kind := ""
var last_cell := -1
var fault := ""


static func tr2(vi: String, en: String) -> String:
	return en if OdLocale.language == "en" else vi


static func active(stage: Dictionary) -> bool:
	return stage.get("id") is int and int(stage.id)==91 and stage.get("mode","")=="" and stage.get("goal")=="eliminate" and stage.get("gate_routes") is Dictionary


static func postlude_exists() -> bool:
	return GameData.stage_count()>=91 and active(GameData.stage(91))


## Map and Yard default to the completed meal; only a deliberate Map selection
## may enter optional 91. No new saved opt-in flag.
static func default_stage(claimed: int, unlocked: int) -> int:
	return mini(unlocked,90) if claimed==90 and postlude_exists() else unlocked


static func side_name(side: int) -> String:
	return tr2("trái","left") if side==0 else tr2("phải","right")


func setup(sim: DogBattle) -> void:
	desired=-1;initial=-1;pending=-1;authored_default=0;serial=0;last_kind="";last_cell=-1;fault=""
	physical.clear()
	if sim==null or not active(sim.stage): return
	authored_default=0 if sim.stage.gate_routes.initial=="left" else 1
	var state := sim.gate_state()
	if sim.tick!=0 or not state.has_all(["desired","open","pending","initial"]):
		fault="gate view must start at actual tick zero"
		return
	desired=int(state.desired)
	initial=int(state.initial)
	pending=int(state.pending)
	physical.assign(state.open)
	if not _stable(): fault="invalid gate initial presentation"


func _stable() -> bool:
	if desired not in [0,1] or initial not in [0,1] or physical.size()!=2: return false
	if not physical[desired]: return false
	return pending==GATES[1-desired] if physical[1-desired] else pending==-1


func apply(effect: Dictionary) -> void:
	var kind:=String(effect.kind)
	var cell:=int(effect.from)
	var side:=GATES.find(cell)
	if desired<0 or side<0 or kind not in EFFECTS or not fault.is_empty():
		fault="gate effect outside displayed scope"
		return
	match kind:
		"gate_select":
			var next:=int(effect.amount)
			if next!=1-desired or side!=desired or int(effect.to)!=GATES[next]:
				fault="unexpected displayed gate selection";return
			desired=next
		"gate_cancel_defer":
			if pending!=cell or side!=desired or not physical[side]:
				fault="unexpected displayed gate cancellation";return
			pending=-1
		"gate_open":
			if side!=desired or physical[side]:
				fault="unexpected displayed gate open";return
			physical[side]=true
		"gate_defer":
			if side==desired or not physical[side] or pending!=-1 or int(effect.amount) not in [0,1]:
				fault="unexpected displayed gate deferral";return
			pending=cell
		"gate_close":
			if side==desired or not physical[side] or pending not in [-1,cell]:
				fault="unexpected displayed gate closure";return
			physical[side]=false
			pending=-1
	last_kind=kind;last_cell=cell;serial+=1


func state() -> Dictionary:
	if desired<0:return {}
	return {"desired":desired,"open":physical.duplicate(),"pending":pending,"initial":initial}


func mismatch(sim: DogBattle) -> String:
	if not fault.is_empty(): return fault
	if active(sim.stage) and (not _stable() or state()!=sim.gate_state()):
		return "displayed gate state differs after queue drain"
	return ""


func kind(side: int) -> String:
	if physical.size()!=2:return "closed"
	return "pending" if pending==GATES[side] else ("open" if physical[side] else "closed")


static func state_name(value: String) -> String:
	match value:
		"open":return tr2("Mở","Open")
		"pending":return tr2("Chờ đóng · vẫn mở","Pending · still open")
		_:return tr2("Đóng","Closed")


func status(setup_mode: bool, formation: Array[int]) -> String:
	if desired<0:return ""
	if pending>=0:return tr2("Hai lối mở · chờ đóng","Both open · pending")
	if setup_mode and formation.has(PLATES[0])==formation.has(PLATES[1]):
		return tr2("Mặc định %s","Default %s")%side_name(authored_default)
	return tr2("Lối %s mở","%s gate open")%side_name(desired)


func accessible() -> String:
	if desired<0:return ""
	return tr2("Chọn lối %s. Trái: %s. Phải: %s.","Selected %s. Left: %s. Right: %s.") % [
		side_name(desired),state_name(kind(0)),state_name(kind(1))]


func teaching() -> String:
	return tr2("Đặt cún lên dấu để mở lối đó. Cả hai/không: mặc định %s.",
		"Place a pup on a plate to open its path. Both/none: default %s.")%side_name(authored_default)


static func detail() -> String:
	return tr2("Cún tự đi tới dấu bên kia ở cuối lượt mới đổi lối. Đứng yên hay bị đẩy không tính.",
		"Only a dog's own completed move onto the other plate switches routes. Standing or being pushed does not.")


static func goal_text() -> String:
	return tr2("Cún tự đổi lối khi tới ô dấu. Đuổi hết quái.","Dogs switch routes by reaching plates. Clear all foes.")


func receipt() -> String:
	if last_kind=="gate_defer":return tr2("Lối cũ vẫn mở, chờ đóng.","Old path stays open, pending closure.")
	if last_kind=="gate_cancel_defer":return tr2("Đã bỏ chờ đóng.","Pending closure cancelled.")
	if last_kind=="gate_close":return tr2("Đã đóng lối %s.","%s gate closed.")%side_name(GATES.find(last_cell))
	return tr2("Đã mở lối %s.","%s gate opened.")%side_name(desired)


func cell_name(cell: int) -> String:
	var side:=GATES.find(cell)
	if side>=0:return tr2("Lối %s · %s","%s gate · %s")%[side_name(side),state_name(kind(side))]
	side=PLATES.find(cell)
	return tr2("Dấu sàn %s","%s floor plate")%side_name(side) if side>=0 else ""


func cell_detail(cell: int) -> String:
	var side:=GATES.find(cell)
	if side<0:return detail()
	if kind(side)=="pending":return tr2("Lối vẫn mở; cửa chỉ đóng khi an toàn.","Path stays open. Closes when safe.")
	if kind(side)=="closed":return tr2("Chặn bước/đáp, không chặn đòn xa.","Blocks movement/landing, not ranged attacks.")
	return tr2("Lối này đi qua được.","This path is open.")


static func draw_glyph(canvas: CanvasItem, at: Vector2, r: float, value: String) -> void:
	# Separated posts, a solid bar, or an hourglass: shape alone distinguishes states.
	canvas.draw_rect(Rect2(at-Vector2.ONE*(r+1.5),Vector2.ONE*(2*r+3.0)),INK)
	var color:=MINT if value=="open" else (AMBER if value=="pending" else CREAM)
	var h:=r*.68
	if value=="pending":
		var points:=PackedVector2Array([at+Vector2(-r*.64,-h),at+Vector2(r*.64,-h),at+Vector2(-r*.64,h),at+Vector2(r*.64,h),at+Vector2(-r*.64,-h)])
		canvas.draw_polyline(points,color,maxf(1.35,r*.28),true)
	else:
		for x: float in [-r*.65,r*.65]:
			canvas.draw_line(at+Vector2(x,-h),at+Vector2(x,h),color,maxf(1.6,r*.32),true)
		if value=="closed":canvas.draw_line(at+Vector2(-r*.65,0),at+Vector2(r*.65,0),color,maxf(2.,r*.45),true)


func draw_header(canvas: Control) -> void:
	if desired<0:return
	for side: int in 2:draw_glyph(canvas,Vector2(10+side*21,canvas.size.y*.5),6.5,kind(side))


static func _tile(origin: Vector2, s: float, cell: int) -> Vector2:
	@warning_ignore("integer_division")
	return origin+Vector2(cell%5,cell/5)*s


func draw_floor(canvas: CanvasItem, origin: Vector2, s: float) -> void:
	if desired<0:return
	for side: int in 2:
		var p:=_tile(origin,s,GATES[side])
		var closed:=not physical[side]
		# Low timber centered on the logical tile; pending has the same open gap.
		var a:=p+Vector2(.23,.54)*s
		var b:=p+Vector2(.77,.54)*s
		var w:=clampf(s*.065,2.7,5.)
		for at: Vector2 in [a,b]:
			canvas.draw_line(at-Vector2(0,s*.17),at+Vector2(0,s*.15),INK,w+2.5,true)
			canvas.draw_line(at-Vector2(0,s*.17),at+Vector2(0,s*.15),WOOD,w,true)
			canvas.draw_circle(at-Vector2(0,s*.17),w*.52,CREAM,true,-1.,true)
		if closed:
			canvas.draw_line(a,b,INK,w*1.65+2.,true)
			canvas.draw_line(a,b,WOOD,w*1.65,true)
			canvas.draw_line(a-Vector2(0,w*.3),b-Vector2(0,w*.3),CREAM,1.5,true)
		var plate:=_tile(origin,s,PLATES[side])
		var color:=MINT if side==desired else CREAM
		var edge:=Rect2(plate+Vector2.ONE*s*.22,Vector2.ONE*s*.56)
		# Four inset L-corners; unlike static rocks, plates are legal placement.
		for d: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
			var at:=edge.get_center()+d*edge.size*.5
			var points:=PackedVector2Array([at-Vector2(d.x*s*.14,0),at,at-Vector2(0,d.y*s*.14)])
			canvas.draw_polyline(points,INK,4.,true)
			canvas.draw_polyline(points,color,2.3 if side==desired else 1.5,true)


func draw_badges(canvas: CanvasItem,origin: Vector2,s:float)->void:
	if desired<0:return
	for side:int in 2:
		var r:=clampf(s*.09,4.,5.8)
		draw_glyph(canvas,_tile(origin,s,GATES[side])+Vector2(s*.5,r+3.),r,kind(side))
		var at:=_tile(origin,s,PLATES[side])+Vector2(s*.5,r+3.)
		# Simple notched square/chevron, not the paired lamp or allegiance marker.
		var box:=Rect2(at-Vector2.ONE*(r+1.3),Vector2.ONE*(2*r+2.6))
		canvas.draw_rect(box,INK)
		var color:=MINT if side==desired else CREAM
		canvas.draw_rect(box.grow(-1.5),color,false,1.3)
		var dir:float=-1. if side==0 else 1.
		var points:=PackedVector2Array([at+Vector2(-dir*r*.38,-r*.55),at+Vector2(dir*r*.36,0),at+Vector2(-dir*r*.38,r*.55)])
		canvas.draw_polyline(points,color,2. if side==desired else 1.35,true)
