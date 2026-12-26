class_name RecoveryGuide
extends RefCounted
## Read-only opportunities for real owned participants, not a winning strategy.
static func inspect(player: Player, stage_n: int, level_open: bool, gear_open: bool, meals_open: bool) -> Dictionary:
	var owned: Array[String] = []
	var train: Array[String] = []
	for id: String in player.team_for_stage(stage_n):
		if player.state.dogs.has(id):
			owned.append(id)
			if level_open and player.max_affordable_level(id) > int(player.state.dogs[id].level):
				train.append(id)
	var gear := {}
	if gear_open:
		# One positive unworn stack is an opportunity, not a stack for every dog.
		for key: String in player.state.bag:
			var parts := key.split(":")
			if parts.size() != 2 or not parts[1].is_valid_int() or int(parts[1]) not in [1,2,3] or int(player.state.bag[key]) <= 0:
				continue
			var item: Dictionary = GameData.item(parts[0])
			var slot: String = item.get("slot", "")
			if slot not in GameData.SLOTS:
				continue
			var tier := int(parts[1])
			for id: String in owned:
				var worn: Dictionary = player.state.dogs[id].gear.get(slot,{})
				if worn.get("item","") != parts[0] or int(worn.get("tier",0)) != tier:
					gear = {"dog": id, "slot": slot}
					break
			if not gear.is_empty():
				break
	var meal: Dictionary = player.state.meal
	return {"train": train, "gear": gear, "meal": meals_open,
		"meal_id": String(meal.id) if meals_open and int(meal.left) > 0 and Player.MEALS.has(meal.id) else "",
		"meal_left": int(meal.left) if meals_open and int(meal.left) > 0 and Player.MEALS.has(meal.id) else 0}
