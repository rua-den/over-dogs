extends SceneTree
## Unlike isolated microfixtures, consume the exact post-M82 save and earned dog's real level/gear.
## Owned team API chooses legal complete teams; no direct edits to stats, simulation flags, clocks or hazards.
const TEAMS:=[["dom","vang","bap","milo","muc"],["muc","dom","lap","bong","vang"],["xoay","dau","xu","bao","dom"]]
var rng:=RandomNumberGenerator.new()
func _init()->void:
	var a:=OS.get_cmdline_user_args()
	if a.size()!=1 or not a[0].begins_with("/tmp/overdogs-c13-qa-native-"):quit(2);return
	var p:=Player.new(SaveStore.new(a[0]).load_state().player)
	if not p.owns_dom():quit(2);return
	rng.seed=8213957
	var cases:=0;var casts:={};var stops:={};var durations:={};var twins:=0;var fail:=0;var digest:=""
	for n in [68,69,74,79,80,82]:
		for team:Array in TEAMS:
			if not p.set_team(team).ok:quit(2);return
			for meal:String in ["chao","comnam","xuong"]:
				p.choose_meal(meal)
				var formpool:=range(15,30)
				for k in 24:
					var free:=formpool.duplicate();var way:Array[int]=[]
					if n in [80,82]:way.append(22);free.erase(22)
					while way.size()<5:way.append(free.pop_at(rng.randi_range(0,free.size()-1)))
					if n in [80,82]:
						var pick:=rng.randi_range(0,4);way[0]=way[pick];way[pick]=22
					var sq:=p.squad_for_stage(n);var st:=Progression.stage_for_battle(n);var sim:=DogBattle.create(st,way,sq,Progression.foe_pm(n))
					if sim==null:quit(2);return
					sim.run();var ownturn:=0;var prev=-1
					var outstanding:={};var dom:int=team.find("dom")
					for evt:Dictionary in sim.events:
						if evt.actor==dom:ownturn+=1
						if evt.get("skill","")=="brace":
							if evt.actor!=dom or ownturn%4!=0 or evt.actor==evt.target:fail+=1
							casts[n]=int(casts.get(n,0))+1
						for e:Dictionary in evt.effects:
							if e.kind=="brace":
								var len:int=e.to-evt.tick
								durations[len]=int(durations.get(len,0))+1
								if len!=12 or (e.unit in outstanding and outstanding[e.unit]>evt.tick):fail+=1
								outstanding[e.unit]=e.to
							if e.kind=="brace_stop":
								if e.unit not in outstanding or evt.tick>=int(outstanding[e.unit]) or e.source not in ["gust","magnet"]:fail+=1
								for e2:Dictionary in evt.effects:
									if e2.unit==e.unit and e2.kind=="push":fail+=1
								stops[n]=int(stops.get(n,0))+1;outstanding.erase(e.unit)
					if n in [79,80,82] and casts.get(n,0)>0:fail+=1
					if cases%19==0:
						var twin:=DogBattle.create(st,way,sq,Progression.foe_pm(n));twin.record_events=false
						if twin.run()!=sim.result():fail+=1
						twins+=1
					cases+=1;digest=(digest+JSON.stringify([n,team,meal,way,sim.reason,sim.tick])).sha256_text()
	print("REAL_EARNED_DOM level=",p.state.dogs.dom.level," cases=",cases," casts_by_stage=",casts," prevented_by_stage=",stops," duration_ticks=",durations," no_events_result_twins=",twins," failures=",fail," digest=",digest)
	quit(0 if fail==0 and stops.get(68,0)>0 and stops.get(69,0)>0 else 1)
