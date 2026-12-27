extends "res://ui/screens/screen.gd"
## Native chooser and result panel. This screen never grants currency, recruits
## loaners or changes the campaign team. The host owns the fight, clock and save.
signal fight_requested(week: int, ids: Array[String])
const Ch := preload("res://meta/challenges.gd")
var week: int
var selected_ids: Array[String]=[]
var dog_buttons: Dictionary={}
var count_label: Label
var reward_label: Label
var result_label: Label
var lock_notice: Label

func build() -> void:
	week=int(args.get("week", Ch.week_index(int(Time.get_unix_time_from_system()))))
	frame("Trùm tuần")
	if app.unsaved != "":
		body.add_child(wrapped("Chưa lưu được biên nhận. Đừng đóng game.", 16, UiTheme.INK, true))
		primary("Tải lại" if app.unsaved == "conflict" else "Thử lại", app.retry_save)
		return
	var config:=Ch.weekly_stage(player.state.claimed,week)
	if config.is_empty():
		lock_notice=wrapped("Qua màn 30 để thử sức cả 12 cún, kể cả những bạn chưa về đàn." if player.state.claimed<30 else "Chưa xác định được tuần chơi. Kiểm tra giờ máy.")
		body.add_child(lock_notice)
		return
	var overview:=card(body)
	overview.add_child(wrapped(OdLocale.encounter_title(config,config.name),18,UiTheme.INK,true))
	overview.add_child(wrapped("Chọn 1–5 cún. Cấp 20 • 1 sao • không đồ, không món ăn. Đội trong sân của bạn không thay đổi.",15))
	var paid: int=player.state.get("weekly_last_paid",-1)
	reward_label=wrapped("Thắng lần đầu tuần: 2 bánh thưởng.",14,UiTheme.GOLD,true)
	if paid==week: reward_label.text="Đã nhận 2 bánh tuần này. Vẫn có thể đấu lại."
	elif paid>week: reward_label.text="Giờ máy đang sớm hơn tuần đã nhận. Có thể tập, không nhận thêm bánh."
	overview.add_child(reward_label)
	if args.get("result") is Dictionary:
		var result: Dictionary=args.result
		var receipt: Dictionary=result.get("receipt",{})
		result_label=wrapped("",15,UiTheme.INK,true)
		if result.get("outcome")=="won":
			if receipt.get("ok",false) and receipt.get("first_clear",false):
				result_label.text=OdLocale.text("Thắng trùm! +%d bánh thưởng.", int(receipt.get("treats",0)))
			elif receipt.get("ok",false):
				result_label.text=OdLocale.text("Thắng trận tập. Không cộng bánh lần nữa.")
			else:
				result_label.text=OdLocale.text("Thắng trận, nhưng không nhận thưởng.")
		else:
			result_label.text=OdLocale.text("Chưa hạ được trùm. Đổi đội hình rồi thử lại, không mất lượt.")
		if int(result.get("week",week))!=week:
			result_label.text+=OdLocale.text(" Đây là kết quả của tuần trước.")
		overview.add_child(result_label)
	# Restore *this* mode's selection. For a new visit default to the normal
	# team; removing a cún here doesn't remove it from the actual campaign.
	var initial: Variant=args.get("selected", player.state.team)
	if initial is Array:
		for id: Variant in initial:
			if id is String and (id!="dom" or player.owns_dom()) and id in GameData.DOG_IDS and not selected_ids.has(id) and selected_ids.size()<5:
				selected_ids.append(id)
	count_label=wrapped("",15,UiTheme.INK,true)
	body.add_child(count_label)
	for id: String in GameData.DOG_IDS:
		if id=="dom" and not player.owns_dom(): continue
		var line:=row(body,6)
		var source:=GameData.dog(id)
		line.add_child(portrait(source.art,40.0))
		var entry:=button("",_toggle.bind(id),40,52)
		entry.alignment=HORIZONTAL_ALIGNMENT_LEFT
		entry.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		entry.clip_text=true
		dog_buttons[id]=entry
		line.add_child(entry)
	primary("Vào trận", _fight)
	_refresh()

func _toggle(id: String) -> void:
	if selected_ids.has(id): selected_ids.erase(id)
	elif selected_ids.size()<5: selected_ids.append(id)
	else:
		toast_label.text="Đã đủ 5. Bỏ chọn một cún để đổi chỗ."
		toast_label.visible=true
		return
	toast_label.visible=false
	_refresh()

func _refresh() -> void:
	count_label.text=OdLocale.text("Đã chọn %d/5 · chọn lại để bỏ", selected_ids.size())
	for id: String in dog_buttons:
		var index:=selected_ids.find(id)
		var owned: bool=player.state.dogs.has(id)
		var entry: Button=dog_buttons[id]
		# Canonical roster names, never change source data or normalized records.
		entry.text=("%d. " % (index+1) if index>=0 else "+ ") + str(GameData.dog(id).name) + OdLocale.text(" · Trong đàn" if owned else " · Mượn")
		UiTheme.decorate(entry, "home" if owned else "loan", 24)
		entry.accessibility_name=entry.text
		entry.tooltip_text=entry.text
		UiTheme.set_gold(entry,index>=0)
	primary_button.disabled=selected_ids.is_empty()

func _fight() -> void:
	if Ch.weekly_stage(player.state.claimed,week).is_empty() or Ch.weekly_squad(selected_ids,player.owns_dom()).is_empty(): return
	fight_requested.emit(week,selected_ids.duplicate())

func back() -> void:
	app.go("map")
