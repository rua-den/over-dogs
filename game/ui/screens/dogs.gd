extends "res://ui/screens/screen.gd"
## Các cún đang có. Chạm để xem và chăm.

var dog_buttons: Dictionary = {}


func build() -> void:
	frame("Đàn chó")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	for id: String in player.state.dogs:
		var dog: Dictionary = player.state.dogs[id]
		var name := UiTheme.label(player.dog_name(id), 15, UiTheme.INK, true)
		var info := UiTheme.label("Cấp %d%s" % [dog.level, " · %d★" % dog.star if app.unlocked("stars") else ""],
				13, UiTheme.MUTED)
		var node := tile(func() -> void: app.go("dog", {"dog": id}), Vector2(108, 154),
				[portrait(GameData.dog(id).art, 76), name, info], id in player.state.team)
		fit_card_name(name, node)
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(node)
		dog_buttons[id] = node
	var waiting: int = GameData.DOG_IDS.size() - player.state.dogs.size()
	var note := "Viền vàng là đội đang ra trận."
	if waiting > 0:
		note += " Còn %d cún đang đợi trên đường." % waiting
	body.add_child(wrapped(note, 14, UiTheme.MUTED, false, true))
