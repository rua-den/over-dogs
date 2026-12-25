extends "res://ui/screens/screen.gd"
## Các cún đang có. Chạm để xem và chăm.

var dog_buttons: Dictionary = {}


func build() -> void:
	DogView.yard_backdrop(self)
	frame(OdLocale.text("Đàn chó"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	for id: String in player.state.dogs:
		var dog: Dictionary = player.state.dogs[id]
		var name := UiTheme.label("", 15, UiTheme.INK, true)
		name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name.text = player.dog_name(id)
		var info := UiTheme.label(OdLocale.text("Cấp %d%s", [dog.level, " · %d★" % dog.star if app.unlocked("stars") else ""]),
				13, UiTheme.MUTED)
		var node := tile(func() -> void: app.go("dog", {"dog": id}), Vector2(108, 154),
				[portrait(GameData.dog(id).art, 76), name, info], id in player.state.team)
		if id in player.state.team:
			var badge := TextureRect.new()
			badge.texture = UiTheme.icon("check")
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			badge.size = Vector2(20, 20)
			badge.position = Vector2(5, 5)
			node.add_child(badge)
		fit_card_name(name, node)
		node.accessibility_name = name.text + " · " + info.text + OdLocale.text(" · Trong đàn") + (" · " + OdLocale.text("Đội") if id in player.state.team else "")
		node.tooltip_text = node.accessibility_name
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(node)
		dog_buttons[id] = node
	var waiting: int = GameData.DOG_IDS.size() - player.state.dogs.size()
	var note := OdLocale.text("Viền xanh ngọc đánh dấu đội đang ra trận.")
	if waiting > 0:
		note += OdLocale.text(" Còn %d cún đang đợi trên đường.", waiting)
	body.add_child(wrapped(note, 14, UiTheme.MUTED, false, true))
