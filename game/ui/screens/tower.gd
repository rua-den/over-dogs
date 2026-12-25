extends "res://ui/screens/screen.gd"
## Tháp đèn: tuyến riêng, không có màn chiến dịch hay giới hạn số lượt.

const Challenges := preload("res://meta/challenges.gd")
const RULE_NAMES := {
	"rush": "Quái chạy nhanh",
	"stakes": "Giữ cọc đèn",
	"armor": "Quái có vỏ",
	"hunt": "Quái săn cún yếu",
	"dusk": "Đèn tắt sớm",
	"sweep": "Hai trùm quét hàng",
}

var selected := 1
var floor_buttons: Dictionary = {}
var _detail: VBoxContainer
var _floor_status: Label


func back() -> void:
	app.go("map")


func build() -> void:
	frame("Tháp đèn", true)
	var highest: int = int(player.state.tower_cleared)
	selected = clampi(int(args.get("floor", highest + 1)), 1, mini(Challenges.FLOORS, highest + 1))
	body.add_child(wrapped(OdLocale.text("Đã qua %d/%d tầng · Không giới hạn lượt", [highest, Challenges.FLOORS]), 16, UiTheme.INK, true))
	body.add_child(wrapped(OdLocale.text("Xu %s · Bánh thưởng %s", [Player.group(player.state.coins), Player.group(player.state.treats)]), 15, UiTheme.GOLD, true))
	var shop_button := button("Đổi quà",func() -> void: app.go("shop",{"from":"tower"}))
	UiTheme.decorate(shop_button, "chest", 24)
	body.add_child(shop_button)
	if app.unlocked("weekly"):
		var weekly_button := button("Đến trùm tuần", func() -> void: app.go("weekly"), 96, 52)
		UiTheme.decorate(weekly_button, "flag", 24)
		body.add_child(weekly_button)
	body.add_child(wrapped("Dùng đội đã nuôi. Không dùng bữa ăn chiến dịch, không tốn cơm khi thua. Quà lần đầu mỗi tầng.", 14, UiTheme.MUTED))
	_detail = card(body, UiTheme.PRIMARY)
	_floor_status = wrapped("", 17, UiTheme.INK, true)
	_detail.add_child(_floor_status)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	for n: int in range(1, Challenges.FLOORS + 1):
		var node := button(str(n), _select.bind(n), 56, 52)
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		node.add_theme_font_size_override("font_size", 15)
		node.disabled = Challenges.tower_stage(player.state.claimed, highest, n).is_empty()
		if n <= highest:
			UiTheme.decorate(node, "check", 24)
		elif node.disabled:
			UiTheme.decorate(node, "lock", 24)
		var semantic := OdLocale.text("Tầng %d", n)
		if n <= highest:
			semantic += " · " + OdLocale.text("Đã nhận quà tầng này; đánh lại miễn phí.")
		node.accessibility_name = semantic
		node.tooltip_text = semantic
		grid.add_child(node)
		floor_buttons[n] = node
	primary("", func() -> void: app.open_tower(selected))
	_show_floor()


func _select(n: int) -> void:
	if Challenges.tower_stage(player.state.claimed, player.state.tower_cleared, n).is_empty():
		return
	selected = n
	_show_floor()


func _show_floor() -> void:
	var stage := Challenges.tower_stage(player.state.claimed, player.state.tower_cleared, selected)
	if stage.is_empty():
		primary_button.disabled = true
		return
	for n: int in floor_buttons:
		UiTheme.set_gold(floor_buttons[n], n == selected)
	for node: Node in _detail.get_children():
		if node != _floor_status:
			_detail.remove_child(node)
			node.queue_free()
	_floor_status.text = OdLocale.text("Tầng %d · %s", [selected, OdLocale.text(RULE_NAMES.get(stage.rule, stage.rule))])
	_detail.add_child(wrapped(String(stage.tip), 14, UiTheme.MUTED))
	var done: bool = selected <= player.state.tower_cleared
	var reward := "Đã nhận quà tầng này; đánh lại miễn phí."
	if not done:
		reward = OdLocale.text("Thưởng lần đầu: %d xu", 4 + selected)
		if selected % 5 == 0:
			reward += OdLocale.text(" + 1 bánh thưởng")
		if selected == Challenges.FLOORS:
			reward += OdLocale.text(" + Tuyết về đàn")
	# Reuse is identified on screen; no promise of final tower art.
	_detail.add_child(wrapped("Sân tháp dùng nền tạm.", 13, UiTheme.MUTED))
	_detail.add_child(wrapped(reward, 14, UiTheme.GOLD, true))
	primary_button.text = OdLocale.text("Đánh lại tầng %d" if done else "Đánh tầng %d", selected)
