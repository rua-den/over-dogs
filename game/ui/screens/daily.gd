extends "res://ui/screens/screen.gd"
## Day 2+: same yard chest, with its two shares visible separately. The menu
## only emits requests; the host validates today's ledger again and persists it.
const Daily := preload("res://meta/daily_quests.gd")
signal claim_requested(kind: String)
signal fight_requested
var chest_button: Button
var quest_button: Button
var quest_hint: Label

func build() -> void:
	frame("Quà hôm nay")
	var ledger: Dictionary = args.get("ledger", {})
	if ledger.is_empty():
		body.add_child(wrapped("Chưa đọc được ngày trên máy. Quay lại sau nhé.",16,UiTheme.MUTED))
		return
	var cleared := int(player.state.claimed)
	# Preview the same capped stage basis Daily.claim will actually pay.
	var stage := int(ledger.basis) if int(ledger.basis) > 0 else clampi(cleared, 1, Daily.MAX_STAGE)
	var eco := GameData.economy()
	var rice := int(eco.stage_reward.rice_base)+int(eco.stage_reward.rice_per_stage)*stage
	var chest_shares := int(eco.daily.chest_stage_rewards) - (1 if ledger.split else 0)
	var nstone := int(eco.stage_reward.stone)
	var chest := card(body)
	chest.add_child(wrapped("Rương vắng nhà",18,UiTheme.INK,true))
	chest.add_child(wrapped(OdLocale.text("%s cơm · %s đá · %d mảnh %s", [
		Player.group(chest_shares*rice), Player.group(int(eco.daily.stone)+chest_shares*nstone),
		eco.daily.shards, player.dog_name(player.state.focus)]),15,UiTheme.INK))
	chest_button = button(OdLocale.text("Đã mở rương" if ledger.chest else "Mở rương"),
		func() -> void: claim_requested.emit("chest"),56,56)
	UiTheme.decorate(chest_button, "check" if ledger.chest else "chest")
	if ledger.chest:
		UiTheme.icon_only(chest_button, "check", "Đã mở rương")
	chest_button.disabled = ledger.chest
	chest.add_child(chest_button)
	if ledger.split:
		var quest := card(body)
		quest.add_child(wrapped("Dẫn đàn ra trận",18,UiTheme.INK,true))
		quest_hint = wrapped(OdLocale.text("Đã nhận thưởng hôm nay." if ledger.quest else
			("Đã xong một trận. Nhận phần của đàn nhé!" if ledger.finished else
			"Chơi hết 1 trận ở bản đồ thường. Thắng hoặc thua đều tính.")),15,UiTheme.INK)
		quest.add_child(quest_hint)
		quest.add_child(wrapped(OdLocale.text("%s cơm · %s đá · %d xu", [Player.group(rice),nstone,Daily.QUEST_COINS]),15,UiTheme.GOLD))
		quest_button = button(OdLocale.text("Đã nhận nhiệm vụ" if ledger.quest else
			("Nhận quà nhiệm vụ" if ledger.finished else "Tới bản đồ")),func() -> void:
				if ledger.finished: claim_requested.emit("quest")
				else: fight_requested.emit(),56,56)
		UiTheme.decorate(quest_button, "check" if ledger.quest else ("chest" if ledger.finished else "map"))
		if ledger.quest:
			UiTheme.icon_only(quest_button, "check", "Đã nhận nhiệm vụ")
		quest_button.disabled = ledger.quest
		quest.add_child(quest_button)
	var shop_button := button("Đổi quà",func() -> void: app.go("shop",{"from":"daily"}))
	UiTheme.decorate(shop_button, "chest", 24)
	body.add_child(shop_button)
	var feedback: String = args.get("feedback","")
	if feedback != "":
		_show_feedback(feedback)


func _show_feedback(feedback: String) -> void:
	toast_label.text=feedback
	toast_label.visible=true
