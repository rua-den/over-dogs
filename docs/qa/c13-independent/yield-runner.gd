extends SceneTree
## Nonshipping C13 private fixtures. Distinct layouts + carriers from advisor's canonical witness matrix.
const SPECS := [[80,[12,6],[],["chuot","chuot","bo","qua"],[10,14,8,3],5250],[81,[11,5],[6,8],["coc","chuot-lau","doi-kho","bo"],[10,14,2,9],5600],[82,[13,7,2],[8],["bo","chuot-lau","doi-kho","coc","qua"],[11,10,0,14,4],5900]]
const TEAMS:=[[ "vang","milo","muc","bap","lap"],["milo","bap","tuyet","xoay"],["muc","lap","bap","may","vang"]]
const LEVELS:=[36,52,60]
const SEED:=130082
const SAMPLES:=32
var failures:=0
var yield_count:=0
var mismatch:=0
func _init()->void:
	var rng:=RandomNumberGenerator.new();rng.seed=SEED
	var forms:=[]
	for count:int in [4,5]:
		var parts:=[]
		for k:int in SAMPLES:
			var pile:=range(15,30);pile.erase(22)
			var row:Array[int]=[22]
			for j:int in count-1:row.append(pile.pop_at(rng.randi_range(0,pile.size()-1)))
			var carrier_idx:int=k%count
			row[0]=row[carrier_idx];row[carrier_idx]=22
			parts.append(row)
		forms.append(parts)
	var outcomes:={};var wipes:=0;var stranded:=0;var early:=0;var runs:=0;var ticks:=0;var marks:=0;var formsig:=""
	for sp:Array in SPECS:
		var st:Dictionary={"id":sp[0],"goal":"relay","relay":{"start":22,"waypoints":sp[1]},"foes":[],"blocked_cells":sp[2]}
		for i:int in sp[3].size():
			var f:=GameData.foe(sp[3][i]).duplicate(true);f.cell=sp[4][i];st.foes.append(f)
		for lev:int in LEVELS:
			for team:Array in TEAMS:
				var sq:Array[Dictionary]=[]
				for id:String in team:
					var unit:=Progression.build_unit(id,{"level":lev,"star":2,"gear":{}},{},team);unit.loaned=false;sq.append(unit)
				for form:Array[int] in forms[team.size()-4]:
					var battle:=DogBattle.create(st,form,sq,int(sp[5]))
					if not battle:failures+=1;continue
					battle.record_events=true
					var silent:=DogBattle.create(st,form,sq,int(sp[5]))
					silent.record_events=false
					var wiped:=-1;var prev:=0;var ev_count:=0;var before_wipe_hash:=""
					while battle.outcome=="" and battle.tick<300:
						var before_foes:=battle._foe_alive
						battle.step();silent.step()
						var alive:=before_foes
						for ei in range(ev_count,battle.events.size()):
							var ev:Dictionary=battle.events[ei]
							if alive>0:before_wipe_hash=(before_wipe_hash+JSON.stringify(ev)).sha256_text()
							for fx:Dictionary in ev.effects:
								var subject:DogUnit=battle.units[int(fx.unit)]
								if fx.kind=="faint" and subject.is_foe:alive-=1
								if fx.get("source","")=="relay_yield":
									yield_count+=1
									if alive!=0 or fx.unit!=ev.actor or ev.actor==battle.relay_carrier or ev.tick!=battle.tick or fx.kind!="move" or LateTerrain.distance(int(fx.from),int(fx.to))!=1 or subject.is_foe:failures+=1
						ev_count=battle.events.size()
						if battle.relay_next!=silent.relay_next or battle.outcome!=silent.outcome or battle.reason!=silent.reason or battle.tick!=silent.tick or alive!=battle._foe_alive:mismatch+=1
						for ui in range(battle.units.size()):
							var loud:DogUnit=battle.units[ui];var quiet:DogUnit=silent.units[ui]
							if loud.cell!=quiet.cell or loud.gauge!=quiet.gauge or loud.acts!=quiet.acts or loud.hp!=quiet.hp:mismatch+=1
						if battle._foe_alive==0 and wiped<0:wiped=battle.tick
						var next:int=battle.relay_next
						if next>prev:
							var carrier:DogUnit=battle.units[battle.relay_carrier]
							if next!=prev+1 or carrier.cell!=sp[1][prev] or carrier.hp<=0:failures+=1
							prev=next;marks+=1
					if battle.reason=="relay_delivered" and (battle.relay_next!=sp[1].size() or battle.units[battle.relay_carrier].hp<=0):failures+=1
					print("CASE ",sp[0],"|",lev,"|",team[0],"|",JSON.stringify(form),"|",wiped,"|",battle.reason,"|",battle.tick,"|",before_wipe_hash)
					runs+=1;ticks+=battle.tick
					outcomes[battle.reason]=int(outcomes.get(battle.reason,0))+1
					if wiped>=0:wipes+=1
					if wiped>=0 and battle.reason=="timeout":
						stranded+=1
						if wiped<=200:early+=1
						if stranded<=10:print("STALLED ",sp[0]," L",lev," ",team," ",form," wipe@",wiped," progress=",battle.relay_next,"/",sp[1].size())
					formsig=(formsig+JSON.stringify([sp[0],lev,team,form,battle.tick,battle.result(),wiped])).sha256_text()
	print("INDEPENDENT_SWEEP cases=",runs," total_ticks=",ticks," waypoints=",marks," early_stranded=",early," wiped_stranded=",stranded," wiped_cases=",wipes," by_reason=",outcomes," invariant_failures=",failures," yield_events=",yield_count," quiet_divergences=",mismatch," trace=",formsig)
	quit(0 if failures==0 and early==0 and runs==864 and mismatch==0 else 1)
