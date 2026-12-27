extends SceneTree
func _init()->void:
	var aa:=OS.get_cmdline_user_args()
	if aa.size()!=2 or not aa[0].begins_with("/tmp/overdogs-c14-qa-reverse") or not aa[1].begins_with("/tmp/overdogs-c14-qa-native"):quit(2);return
	for n:int in [83,86]:
		var d:=str(aa[0]).path_join(str(n));var dest:=d.path_join("save.json")
		var st:=SaveStore.new(d);var state:=st.load_state();var p:=Player.new(state.player,func()->String:return "2026-12-27")
		if st.last_load_status!="ok" or p.state.claimed!=n or not p.owns_dom() or p.state.team!=["vang","muc","milo","bap","lap"]:quit(1);return
		if FileAccess.get_sha256(dest)!=FileAccess.get_sha256(str(aa[1]).path_join("after-%d.json"%n)):quit(1);return
		var playn:int=n+1 if n==83 else n
		var f:Array[int]=[22,16,18,25,29]
		var b:=DogBattle.create(Progression.stage_for_battle(playn),f,p.squad_for_stage(playn),Progression.foe_pm(playn))
		if not b or b.run().outcome!="won" or not b.restoration_finished():quit(1);return
		print("C14_REOPEN claimed=",n," identical=true has_dom=true actual_next_or_replay=",playn," won_at=",b.tick)
	quit(0)
