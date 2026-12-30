extends SceneTree
## UX-005: kết quả thật không cho tên hợp lệ đẩy nút ra khỏi viewport.
const SAVE_DIR := "user://test_ui_result_width"
const BattleScreen := preload("res://ui/battle_screen.gd")
const ResultPanel := preload("res://ui/result_panel.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + what)
func gold(b: Button) -> bool:
	return b.has_theme_stylebox_override("normal")
func frames(n: int=4) -> void:
	for i:int in n:
		await process_frame
func run() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	for f:String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(f))
	var main:Control=load("res://ui/main.tscn").instantiate()
	main.save_directory=SAVE_DIR
	main.today=func()->String:return "2026-12-24"
	root.add_child(main)
	await frames()
	main.player.set_dog_name("WWWWWWWWWWWW")
	for n:int in range(1,21):
		main.player.claim_stage(n)
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(412,915),Vector2i(1100,700)]:
		root.size=dims
		await frames(6)
		for scenario:Array in [[20,1,"lost"],[10,20,"won"]]:
			for id:String in main.player.state.team:
				main.player.state.dogs[id].level=scenario[1]
				main.player.state.dogs[id].gear={}
			main.open_stage(scenario[0])
			await frames(6)
			var battle:BattleScreen=main.battle
			battle.finish_loading()
			battle.set_process(false)
			battle.start_button.pressed.emit()
			battle.skip_intro()
			# Pause is tested via actual button signal, not edited simulator state.
			battle.pause_button.pressed.emit()
			var at:int=battle.sim.tick
			battle._process(0.25)
			check(battle.paused and battle.sim.tick==at,"pause freezes ticks")
			battle.pause_button.pressed.emit()
			check(not battle.paused,"resume")
			var count:=0
			while battle.mode!=BattleScreen.Mode.RESULT and count<15000:
				battle._process(0.25)
				count+=1
			await frames()
			check(battle.mode==BattleScreen.Mode.RESULT and battle.sim.outcome==scenario[2],"actual stage result "+str(scenario[2]))
			if battle.result_panel==null:
				continue
			var panel:ResultPanel=battle.result_panel
			var bounds:=panel.get_global_rect()
			var px_per_unit:=float(dims.x)/root.get_visible_rect().size.x
			var defeat: bool = scenario[2] == "lost"
			check(not panel.stats_scroll.visible and not panel.replay_button.is_visible_in_tree()
				and panel.formation_button.is_visible_in_tree() == defeat,"summary keeps formation visible only on defeat")
			var summary: Array[Button] = [panel.home_button, panel.stats_button]
			var lead: Button = panel.formation_button if defeat else panel.home_button
			if panel.next_button!=null:
				lead=panel.next_button
				summary.append(panel.next_button)
			if panel.recovery_button!=null: lead=panel.recovery_button
			if panel.hint_button!=null: lead=panel.hint_button
			check(panel.lead_button==lead and gold(lead),"one clear next action")
			check(gold(panel.home_button)==(not defeat and panel.next_button==null),"Yard is highlighted only when there is nothing better")
			if defeat:
				summary.append(panel.formation_button)
				panel.show_hint("Thử đổi chỗ: Mực sang phải một ô.","Đổi giúp")
				summary.append(panel.hint_button)
				await frames()
				check(panel.lead_button==panel.hint_button and gold(panel.hint_button) and not gold(panel.formation_button),"hint takes over the highlight")
			for btn:Button in summary:
				check(btn.is_visible_in_tree(),"summary action visible")
				check(bounds.encloses(btn.get_global_rect()),"summary action within bounds")
			panel.stats_button.pressed.emit()
			await frames()
			check(panel.stats_scroll.visible and panel.stats_actions.visible,"stats reveals current fight contributions, secondary actions")
			for btn:Button in [panel.home_button,panel.stats_button,panel.replay_button,panel.formation_button,panel.list_button]:
				check(bounds.encloses(btn.get_global_rect()),"%s %s button '%s' fully visible" % [dims,scenario[2],btn.text])
				check(minf(btn.size.x,btn.size.y)*px_per_unit>=44.0,"target at least 44 px")
			for label:Label in panel.find_children("*","Label",true,false):
				if not label.is_visible_in_tree():
					continue
				if not panel.stats_scroll.is_ancestor_of(label):
					check(bounds.encloses(label.get_global_rect()),"%s %s label within viewport '%s'" % [dims,scenario[2],label.text])
				else:
					check(label.get_global_rect().position.x >= panel.stats_scroll.global_position.x and label.get_global_rect().end.x <= panel.stats_scroll.get_global_rect().end.x, "stats row within horizontal scroll viewport")
				if label.autowrap_mode!=TextServer.AUTOWRAP_OFF:
					check(label.get_visible_line_count()>=label.get_line_count(),"wrapped label not clipped")
			var who:Label=panel.rows[0].get_parent().get_child(0)
			check(who.text.begins_with("WWWWWWWWWWWW"),"owner name remains exact")
			check(panel.rows.size()==main.player.state.team.size(),"all contributions")
			print("RESULT ",dims," stage=",scenario[0]," ",scenario[2]," row name width=",who.size.x," viewport=",bounds.size.x)
			if scenario[2]=="lost":
				panel.replay_button.pressed.emit()
				check(battle.mode==BattleScreen.Mode.FIGHT and battle.sim.tick==0,"actual replay restarts")
			else:
				panel.list_button.pressed.emit()
				await frames()
				check(main.screen_name=="reward","reward screen reached")
	for a:Node in root.find_children("*","AudioStreamPlayer",true,false):
		a.stop()
		a.stream=null
	await create_timer(0.25,true,false,true).timeout
	main.free()
	await frames()
	for f:String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(f))
	DirAccess.remove_absolute(SAVE_DIR)
	print("%s result layout: %d checks; %d failures" % ["PASS" if failures==0 else "FAIL",checks,failures])
	quit(int(failures>0))
