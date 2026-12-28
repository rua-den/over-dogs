extends SceneTree
func _initialize()->void:
	var row:={"id":87,"chapter":15,"name":"Kho dưới mái","goal":"supply_guard","tune_pm":400,"blocked_cells":[20,24,27],"supply":{"cells":[20,24,27],"keep_min":2,"raider_starts":[7]},"foes":[{"foe":"chuot-lau","cell":7},{"foe":"bo","cell":10},{"foe":"coc","cell":14},{"foe":"doi-kho","cell":2}],"tip":"Giữ ít nhất hai thùng."}
	var old:=JSON.stringify(GameData.data())
	var detached:=GameData.data().duplicate(true)
	detached.campaign.chapters.append({"id":15,"name":"Bữa cơm chung"})
	detached.campaign.stages.append(row)
	var errors:=GameData.validate(detached)
	print("DETACHED_VALIDATION ",JSON.stringify(errors))
	print("LIVE_COUNT ",GameData.stage_count()," UNCHANGED ",old==JSON.stringify(GameData.data()))
	quit(0 if errors.is_empty() and GameData.stage_count()==86 and old==JSON.stringify(GameData.data()) else 1)
