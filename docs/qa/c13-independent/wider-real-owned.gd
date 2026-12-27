extends SceneTree
## Independent real roster at organic save-77 stats; mix original owned squads, carrier slot,
## party length, adjacent cluster, asymmetric holes, frozen random formations, actual campaign hazards.
const POOLS=[["vang","muc","milo","bap","lap"],["muc","xoay","bap","xu","milo"],["bao","dau","bong","xu","vang"],["bong","lap","vang","xoay","bap"]]
const CLUSTERS=[[15,16,17,18,19],[20,21,23,24,27],[16,17,18,21,23],[23,24,27,28,29],[20,21,25,26,27],[17,18,19,23,28],[15,20,25,26,21],[23,28,29,19,18]]
var rng:=RandomNumberGenerator.new()
func _init()->void:
	rng.seed=7713808262
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("/tmp/overdogs-c13-qa-frontier77"):quit(2);return
	var p:=Player.new(SaveStore.new(args[0]).load_state().player)
	var uniq:={};var counts:={};var lens:={};var failures:=0;var ticks:=0;var wiped:=0;var stranded:=0;var late:=0;var doublechk:=0;var sig:="";var cycles:=0;var zeros:=0
	for n in [80,81,82]:
		var st:=Progression.stage_for_battle(n);var wp:Array=st.relay.waypoints;var route:int=st.relay.start
		for roster:Array in POOLS:
			if not p.set_team(roster).ok:printerr("INVALID_REAL_ROSTER ",roster);quit(2);return
			for count in range(1,6):
				for k in range(48):
					var off:=k%5;var picked:={}
					for j in count:picked[roster[(j+off)%5]]=true
					var ids:Array=[]
					for id in roster:
						if picked.has(id):ids.append(id)
					var sq:=p.restoration_squad(n,ids)
					var layout:Array[int]=[route];var pile:=range(15,30);pile.erase(route)
					if k<CLUSTERS.size():
						for c:int in CLUSTERS[k]:
							if layout.size()>=count:break
							if not layout.has(c):layout.append(c)
					while layout.size()<count:
						var z:int=pile.pop_at(rng.randi_range(0,pile.size()-1))
						if not layout.has(z):layout.append(z)
					var ci:=rng.randi_range(0,count-1);layout[0]=layout[ci];layout[ci]=route
					var identity:=JSON.stringify([n,ids,layout]);if uniq.has(identity):continue
					uniq[identity]=true; lens[str(count)]=lens.get(str(count),0)+1
					var b:=DogBattle.create(st,layout,sq,Progression.foe_pm(n))
					if b==null:printerr("INVALID ",identity);quit(2);return
					b.record_events=true
					var wipe:=-1;var lastprogress:=0;var prev:=0;var repeated:=0;var state_seen:={};var actualmoves:=0
					while b.outcome=="" and b.tick<300:
						var pre:int=b.units[b.relay_carrier].cell;b.step()
						if b.units[b.relay_carrier].cell!=pre:actualmoves+=1
						if wipe<0 and b._foe_alive==0:wipe=b.tick
						if b.relay_next>prev:
							if b.relay_next!=prev+1 or b.units[b.relay_carrier].cell!=wp[prev] or b.units[b.relay_carrier].hp<=0:failures+=1
							prev=b.relay_next;lastprogress=b.tick
						if wipe>=0:
							var xs:=[prev]
							for u:DogUnit in b.units:
								if not u.is_foe:xs.append(u.cell if u.hp>0 else -1)
							var ss:=str(xs)
							if state_seen.has(ss) and b.tick-int(state_seen[ss])>50:repeated+=1
							elif not state_seen.has(ss):state_seen[ss]=b.tick
					if b.reason=="relay_delivered" and (b.relay_next!=wp.size() or b.units[b.relay_carrier].hp<=0):failures+=1
					counts[b.reason]=counts.get(b.reason,0)+1
					if wipe>=0:wiped+=1
					if b.reason=="timeout" and wipe>=0:
						if wipe<=200 and lastprogress<=235:
							stranded+=1
							if repeated:cycles+=1
							if actualmoves==0:zeros+=1
							if stranded<=16:print("FALSE_TIMEOUT_CANDIDATE ",identity," killed@",wipe," last_marker@",lastprogress," visited=",prev," repeat_states=",repeated," carrier_moves=",actualmoves)
						else:
							late+=1
							if late<=12:print("LATE_TIMEOUT_NEEDS_CLASSIFICATION ",identity," wipe@",wipe," last_marker@",lastprogress," t=",b.tick)
					if uniq.size()%11==0:
						var q:=DogBattle.create(st,layout,sq,Progression.foe_pm(n));q.record_events=false
						if q.run()!=b.result():failures+=1
						doublechk+=1
					ticks+=b.tick;sig=(sig+JSON.stringify([identity,b.reason,b.tick,wipe,lastprogress])).sha256_text()
	print("REAL_OWNED_STRESS unique=",uniq.size()," party_sizes=",lens," counts=",counts," ticks=",ticks," wiped=",wiped," early_stalled=",stranded," other_postwipe_timeouts=",late," repeated50=",cycles," carrier_never_moved=",zeros," same_input_quiet_twins=",doublechk," invariants_failed=",failures," trace=",sig)
	quit(0 if failures==0 and stranded==0 and late==0 else 1)
