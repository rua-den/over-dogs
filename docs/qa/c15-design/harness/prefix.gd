extends SceneTree
## Independent expected replica at *each queued actor*, with actual live director.
const Board=preload("res://ui/board.gd")
const Director=preload("res://ui/battle_fx/director.gd")
var checks:=0
var fails:=0
var deltas:=0
func _initialize():run.call_deferred()
func ck(b:bool,q:String):
	checks+=1
	if not b: fails+=1;printerr("FAIL PREFIX ",q)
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
	var data:Dictionary=clean(JSON.parse_string(FileAccess.get_file_as_string(args[0])))
	for pair:Array in [[15,17,16,25,21],[29,17,16,25,21],[15,21,17,25,16]]:
		var f:Array[int]=[];f.assign(pair)
		var party:Array[Dictionary]=[];party.assign(data.profiles[1].same_owned_squad)
		var sim:=DogBattle.create(Progression.encounter_from_row(data.rows[0]),f,party,data.pm[0])
		var b:=Board.new()
		b.size=Vector2(350,500);root.add_child(b)
		var expect:Dictionary={20:true,24:true,27:true}
		var pending:Dictionary={}
		b.show_sim(sim,true,party)
		ck(b.supply_view.intact==expect and b.supply_view.pending.is_empty(),"initial actual Board")
		var cursor:=0
		while sim.outcome.is_empty():
			sim.step()
			# Sim has executed and may contain additional *future display* actions.
			ck(b.supply_view.intact==expect and b.supply_view.pending==pending,"no future aggregate after sim step")
			if sim.supply_intact!=expect or sim.supply_pending!=pending:deltas+=1
			b.begin_tick()
			while cursor<sim.events.size():
				var evt:Dictionary=sim.events[cursor]
				for effect:Dictionary in evt.effects:
					match effect.kind:
						"supply_warn":pending[int(effect.unit)]=int(effect.from)
						"supply_cancel":pending.erase(int(effect.unit))
						"supply_steal":expect[int(effect.from)]=false;pending.erase(int(effect.unit))
				Director.play(b,evt,1)
				ck(b.supply_view.intact==expect and b.supply_view.pending==pending and b.supply_view.fault.is_empty(),"observer exact prefix from actual actor")
				cursor+=1
			ck(b.supply_view.intact==sim.supply_intact and b.supply_view.pending==sim.supply_pending,"drained exact sim")
		b.free()
		await process_frame
	ck(deltas>=8,"actual event-lag cases observed")
	print("C15_PREFIX checks=",checks," failed=",fails," sim-ahead-delta-ticks=",deltas)
	quit(0 if fails==0 else 1)
