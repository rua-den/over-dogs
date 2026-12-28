extends SceneTree
const Board=preload("res://ui/board.gd")
const Pacing=preload("res://tools/balance/pacing.gd")
var count:=0
var fails:=0
var kinds: Dictionary={}
func _initialize(): run.call_deferred()
func ck(ok:bool,s:String):
	count+=1
	if not ok:fails+=1;printerr("FAIL ",s)
func clean(v:Variant)->Variant:
	if v is float and v==floor(v):return int(v)
	if v is Dictionary:
		var a:Dictionary={}
		for k:Variant in v:a[k]=clean(v[k])
		return a
	if v is Array:return v.map(func(x):return clean(x))
	return v
func run():
	var args:=OS.get_cmdline_user_args()
	var refs:Dictionary=clean(JSON.parse_string(FileAccess.get_file_as_string(args[0])))
	for n:int in [4,8,49,59,84]:
		var squad:Array[Dictionary]=[]
		if n>=84:squad.assign(refs.profiles[1].same_owned_squad)
		else:
			var p:=Player.new(Player.default_state(),func():return "2026-12-28")
			p.claim_daily()
			for j:int in range(1,n):
				Pacing.spend(p,{})
				var z:=p.claim_stage(j)
				ck(z.ok,"valid prior fixture receipt")
				for a:Dictionary in p.unseen_epilogues():p.see("epilogue:"+a.id)
				for id:String in p.unseen_stories():p.see("story:"+id)
			squad=p.squad_for_stage(n)
		var st:=Progression.stage_for_battle(n)
		var form:Array[int]=[22,16,18,25,29];form=form.slice(0,squad.size())
		var pm:=Progression.foe_pm(n)
		ck(st.goal=="hold" and DogBattle.check(st,form,squad,pm).is_empty(),"actual classic hold stage "+str(n))
		var b:=Board.new()
		root.add_child(b);b.size=Vector2(350,450)
		var sim:=DogBattle.create(st,form,squad,pm)
		b.show_sim(sim,false,squad)
		ck(b._stake_accessibility.size()==3,"three accessible native cell states")
		for i:int in sim.stakes.size():
			var s:Dictionary=sim.stakes[i]
			ck(b._stake_glyph_kind(s)=="neutral" and b.cell_buttons[int(s.cell)].accessibility_name.contains(OdLocale.text("Cọc trống")),"actual neutral state corner and accessible string")
		b.show_sim(sim,true,squad)
		while sim.outcome.is_empty():
			sim.step()
			b._sync_stake_accessibility()
			for slot:Dictionary in sim.stakes:
				var kind:=b._stake_glyph_kind(slot)
				kinds[kind]=int(kinds.get(kind,0))+1
				ck(b._stake_accessibility[int(slot.cell)]==kind,"exact actual classic hold state")
		print("ACTUAL_HOLD ",n," ",sim.tick," ",sim.outcome," ",kinds)
		b.free()
		await process_frame
	var probe:=Board.new();root.add_child(probe)
	for px: float in [34.,41.,48.,68.,78.]:
		probe.cell_px=px;probe.origin=Vector2.ZERO
		var rect:=probe._stake_glyph_rect(11)
		var cell:=Rect2(probe.cell_position(11),Vector2.ONE*px)
		ck(cell.encloses(rect) and rect.get_center().x==cell.get_center().x and rect.end.y<cell.position.y+px*.34,"actual glyph rect top-center entirely in own cell "+str(px))
	for state:Array in [[null,false,"neutral"],["ally",false,"ally"],["foe",false,"foe"],["ally",true,"contested"],["foe",true,"contested"],[null,true,"contested"]]:
		ck(probe._stake_glyph_kind({"owner":state[0],"contested":state[1]})==state[2],"explicit shape truth")
	probe.free()
	ck(kinds.size()==4,"actual natural classic hold outcomes exercise four glyphs")
	print("P023_UI_QUICK checks=",count," failed=",fails," states=",kinds)
	quit(0 if fails==0 else 1)
