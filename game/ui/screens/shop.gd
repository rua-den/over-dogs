extends "res://ui/screens/screen.gd"
## No new wearable art or virtual goods beyond the explicitly priced exchanges.
const Exchange := preload("res://meta/exchange.gd")
signal exchange_requested(offer: Dictionary)
var selected := ""
var dog_picker: OptionButton
var shard_button: Button
var stone_button: Button
var treat_button: Button
var details: Label
var wallet: Label
var _entry := "daily"
var _offers: Dictionary = {}


func back() -> void:
	app.go(_entry)


func build() -> void:
	_entry = "tower" if args.get("from") == "tower" and app.unlocked("tower") else "daily"
	frame("Đổi quà")
	wallet = wrapped(OdLocale.text("Có %s xu · %s bánh thưởng", [Player.group(player.state.coins),
		Player.group(player.state.treats)]), 17, UiTheme.GOLD, true)
	body.add_child(wallet)
	body.add_child(wrapped("Đổi tài nguyên cố định. Không ngẫu nhiên, không dùng tiền thật.",14,UiTheme.MUTED))
	dog_picker = OptionButton.new()
	dog_picker.custom_minimum_size.y = 56
	dog_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dog_picker.clip_text = true
	for id: String in GameData.DOG_IDS:
		if not player.state.dogs.has(id):
			continue
		dog_picker.add_item(player.dog_name(id))
		dog_picker.set_item_metadata(dog_picker.item_count - 1, id)
		if id == str(args.get("dog",player.state.focus)):
			dog_picker.select(dog_picker.item_count-1)
	body.add_child(dog_picker)
	if dog_picker.item_count>0:
		if dog_picker.selected<0: dog_picker.select(0)
		selected = dog_picker.get_item_metadata(dog_picker.selected)
	dog_picker.item_selected.connect(_select)
	details = wrapped("",15,UiTheme.INK)
	body.add_child(details)
	shard_button = button(OdLocale.text("%d xu → 1 mảnh cún",Exchange.PRICE_SHARD), _exchange.bind("shard"))
	stone_button = button(OdLocale.text("%d xu → %d đá rèn",[Exchange.PRICE_STONE,Exchange.STONE_GAIN]), _exchange.bind("stone"))
	treat_button = button("1 bánh thưởng → 1 mảnh cún", _exchange.bind("treat"))
	UiTheme.decorate(shard_button, "coin", 24)
	UiTheme.decorate(stone_button, "stone", 24)
	UiTheme.decorate(treat_button, "treat", 24)
	for node: Button in [shard_button,treat_button,stone_button]:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(node)
	body.add_child(wrapped("Giá thử nghiệm. Mũ trang trí chưa mở.",13,UiTheme.MUTED))
	_refresh()
	var feedback: String = args.get("feedback","")
	if feedback!="":
		toast_label.text=feedback
		toast_label.visible=true


func _select(index: int) -> void:
	if index >= 0 and index < dog_picker.item_count:
		selected = dog_picker.get_item_metadata(index)
		_refresh()


func _refresh() -> void:
	if not selected.is_empty():
		var star := int(player.state.dogs[selected].star)
		details.text = OdLocale.text("%s · Sao %d/%d · Có %d mảnh",[player.dog_name(selected),star,
			GameData.economy().growth.max_star,player.state.shards.get(selected,0)])
	for kind: String in ["shard","stone","treat"]:
		var offer := player.exchange_quote(kind, "" if kind=="stone" else selected)
		_offers[kind]=offer
		var node: Button = {"shard":shard_button,"stone":stone_button,"treat":treat_button}[kind]
		node.disabled = not offer.ok or app.unsaved!=""
		node.accessibility_name = node.text
		node.tooltip_text = OdLocale.text(Player.REASONS.get(offer.reason,"")) if not offer.ok else node.text


func _exchange(kind: String) -> void:
	# Snapshot; a rebuilt screen receives a fresh offer and a fresh click.
	var offer: Dictionary = _offers.get(kind,{})
	if offer.get("ok",false) and app.unsaved=="":
		exchange_requested.emit(offer.duplicate(true))
