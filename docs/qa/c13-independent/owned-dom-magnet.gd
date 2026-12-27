extends SceneTree
## Earned permanent L26 Đốm, M74 live magnet with UIs' selected owned teammates and legal gear/food.
const TEAMS=[["dom","bong","bao","xoay","vang"],["dom","xoay","bao","xu","dau"],["muc","bap","dom","milo","lap"],["muc","dom","dau","bong","vang"],["dom","bap","xoay","milo","lap"]]
func _init()->void:
	var dir:=OS.get_cmdline_user_args()[0]
	var rng:=RandomNumberGenerator.new();rng.seed=2026137482
	var done:=0;var warnings:=0;var releases:=0;var casts:=0;var stops:=0;var win:=0;var teamcan:={}
	for kit in range(2):
		var p:=Player.new(SaveStore.new(dir).load_state().player)
		if kit==1:
			for eq in [["vest","field-vest",1],["collar","blue-band",1],["paws","leather-paws",1],["band","guard-band",1]]:p.equip("dom",eq[0],eq[1],eq[2])
		if not p.owns_dom():quit(2);return
		for team:Array in TEAMS:
			if not p.set_team(team).ok:quit(2);return
			for meal:String in ["chao","comnam","xuong"]:
				p.choose_meal(meal)
				var sq:=p.squad_for_stage(74);var stage:=Progression.stage_for_battle(74)
				for i in 180:
					var free:=range(15,30);var f:Array[int]=[]
					for j in 5:f.append(free.pop_at(rng.randi_range(0,free.size()-1)))
					var b:=DogBattle.create(stage,f,sq,Progression.foe_pm(74))
					if b==null:quit(2);return
					b.run();done+=1
					if b.outcome=="won":win+=1
					for ev:Dictionary in b.events:
						if ev.kind=="magnet_warn":warnings+=1
						if ev.kind=="magnet_release":releases+=1
						if ev.skill=="brace":
							casts+=1
							for e:Dictionary in ev.effects:
								if e.kind=="brace" and int(e.to)-ev.tick!=12:quit(2);return
						for e:Dictionary in ev.effects:
							if e.kind=="brace_stop":
								if e.source!="magnet":quit(2);return
								stops+=1
								if stops <=3:print("AUTHENTIC_MAGNET_WEATHER target=",e.unit," release@",ev.tick," team=",team," formation=",f," food=",meal," kit=",kit," outcome=",b.outcome)
					if stops>=3:break
				if stops>=3:break
			if stops>=3:break
		if stops>=3:break
	print("EARNED_M74 search_until_three_or_ceiling attempts=",done," cleared=",win," warnings=",warnings," releases=",releases," casts=",casts," actual_blocks=",stops)
	quit(0 if stops>0 else 1)
