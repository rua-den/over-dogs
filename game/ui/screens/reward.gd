extends "res://ui/screens/screen.gd"
## Sau khi thắng: chuyện cứu cún mới (bỏ qua được), rồi phần thưởng.

const YardDisplay := preload("res://ui/i18n/yard_display.gd")
const BattleScreen := preload("res://ui/battle_screen.gd")
const RecruitRelay := preload("res://ui/story/recruit_relay.gd")
const STORIES := {
	"muc": ["Một chú chó đen trắng đang lùa vịt lạc về bờ.", "Vịt đủ rồi, Mực ngó quanh: còn thiếu một đàn."],
	"milo": ["Có tiếng ư ử dưới gầm xe. Một chú chân ngắn kẹt ở đó.", "Kéo ra được, Milo cắn nhẹ gót cảm ơn rồi đi theo luôn."],
	"bap": ["Một chú lông vàng ngậm chiếc dép, đứng chờ trước cổng.", "Chủ dép đã dọn đi xa. Bắp đặt dép xuống, ở lại."],
	"lap": ["Đống đất động đậy. Cái đuôi dài ló ra trước.", "Lạp Xưởng đào nhầm sang sân mình, thấy vui nên không về."],
	"bao": ["Một cục tròn ngáy giữa sân đình.", "Đánh thức mãi mới dậy. Bánh Bao đi theo mùi cơm."],
	"may": ["Một tiếng hú dài từ đầu xóm, cả đàn dựng tai.", "Mây nghe đàn đáp lại, thế là tìm tới ở luôn."],
	"tuyet": ["Một chú cún trắng đang chờ dưới ngọn đèn trên đỉnh tháp.", "Cả đàn tìm được đường về cùng Tuyết."],
	"dau": ["Một cái mũi đánh hơi dọc bờ đầm.", "Đậu tìm ra lối về, nhưng lối nào cũng dẫn tới đàn mình."],
}


## Vệt sáng nhỏ vẽ ngay bằng UI, không phải clip hoặc bản đồ vũ trụ đã làm.
class Beacon extends Control:
	func _ready() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		var centre := size * 0.5
		draw_circle(centre, 17, Color(0.94, 0.78, 0.33, 0.1))
		draw_circle(centre, 11, Color(0.94, 0.78, 0.33, 0.2))
		var star := PackedVector2Array([centre + Vector2(0, -16), centre + Vector2(4, -4),
			centre + Vector2(15, 0), centre + Vector2(4, 4), centre + Vector2(0, 16),
			centre + Vector2(-4, 4), centre + Vector2(-15, 0), centre + Vector2(-4, -4)])
		draw_colored_polygon(star, Color("#f8df98"))

var results: Array = []
var level_button: Button
var home_button: Button
var skip_button: Button
var map_button: Button
var _next_setup_stage := 0
var arrivals: Array[String] = []
var wear_buttons: Dictionary = {}

const Lamps := preload("res://ui/paired_lamps.gd")
const Supply := preload("res://ui/supply_display.gd")
const Gate := preload("res://ui/gate_display.gd")
const FINAL_EPILOGUE := "trai-dat-an-toan"
const Bag := preload("res://ui/screens/bag.gd")
const YARD := preload("res://assets/bg/san-nha.png")
## Giãn cách giữa hai dòng thưởng.
const BEAT := 0.15

var _stage: int = 1
var _reveal: Tween
## [nhãn, mẫu chữ, số]
var _counts: Array = []
var _rows: Array[Control] = []
var _epilogues: Array[Dictionary] = []
var _presented_epilogues: Array[Dictionary] = []


func back() -> void:
	_continue_from_reward("home")


func build() -> void:
	results = args.get("results", [])
	if app.unsaved != "":
		_show_unsaved()
		return
	_epilogues = player.unseen_epilogues()
	for dog: String in args.get("stories", []):
		arrivals.append(dog)
	for entry: Dictionary in results:
		_stage = entry.stage
		var dog: String = entry.reward.get("dog", "")
		if dog != "":
			arrivals.append(dog)
	# Cún về đàn không qua phần thưởng màn (Mây ở ngày chơi thứ 7).
	if not args.has("stories"):
		for dog: String in player.unseen_stories():
			if not arrivals.has(dog):
				arrivals.append(dog)
	if not arrivals.is_empty():
		_show_story(arrivals[0])
	elif args.get("epilogue_only", false) or (results.is_empty() and not _epilogues.is_empty()):
		_show_epilogues_only()
	else:
		_show_rewards()


## Chưa ghi được thì không bày phần thưởng như đã nhận.
func _show_unsaved() -> void:
	for entry: Dictionary in results:
		_stage = entry.stage
	frame(OdLocale.text("Phần thưởng"), false, false)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(wrapped(OdLocale.text("Chuyện tiếp theo") if results.is_empty() else OdLocale.text("Thắng màn %d!", _stage), 30, UiTheme.GOLD, true, true))
	body.add_child(wrapped(OdLocale.text("Chưa lưu được. Phần thưởng đang được giữ, chưa vào kho. Đừng đóng game."),
			16, UiTheme.INK, false, true))
	home_button = button(OdLocale.text("Về sân"), func() -> void: app.go("home"), 88)
	UiTheme.icon_only(home_button, "home", "Về sân")
	bar.add_child(home_button)
	primary(OdLocale.text("Tải lại" if app.unsaved == "conflict" else "Thử lại"), app.retry_save)


func _clear() -> void:
	for node: Node in get_children():
		remove_child(node)
		node.queue_free()


## Cún mới chạy vào giữa sân.
func _show_story(dog: String) -> void:
	_clear()
	var yard := TextureRect.new()
	yard.texture = YARD
	yard.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	yard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	yard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	yard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	yard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(yard)
	frame("", false, false)
	title_label.get_parent().visible = false
	var name := wrapped(OdLocale.text("Bạn mới: %s", GameData.dog(dog).name), 26, UiTheme.GOLD, true, true)
	name.add_theme_color_override("font_outline_color", UiTheme.BG)
	name.add_theme_constant_override("outline_size", 10)
	body.add_child(name)
	var field := Control.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(field)
	var view := DogView.make(GameData.dog(dog).art, 190 if dog == "dom" else 230, {}, "right")
	view.name = "ArrivalDog"
	# Keep the original native sprite and motion. Đốm's smaller authored cells
	# otherwise appear excessively blocky at cinematic recruitment size.
	if dog == "dom":
		view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	field.add_child(view)
	_run_in.call_deferred(field, view)
	var box := card(body, UiTheme.GOLD)
	var lines := RecruitRelay.arrival_lines(player, dog)
	if lines.is_empty():
		lines.assign(STORIES.get(dog, ["Một bạn mới tìm tới sân."]))
	for line: String in lines:
		box.add_child(wrapped(OdLocale.text(line), 16, UiTheme.INK, false, true))
	skip_button = button(OdLocale.text("Bỏ qua"), _skip, 96)
	UiTheme.icon_only(skip_button, "skip", "Bỏ qua")
	bar.add_child(skip_button)
	primary(OdLocale.text("Đón %s về đàn", GameData.dog(dog).name), _next_story.bind(dog))


func _run_in(field: Control, view: Control) -> void:
	if not is_instance_valid(field) or not is_instance_valid(view):
		return
	var rest := Vector2((field.size.x - view.size.x) / 2.0, maxf(0.0, field.size.y - view.size.y))
	view.position = Vector2(-view.size.x, rest.y)
	view.running = true
	var tween := view.create_tween()
	tween.tween_property(view, "position", rest, 0.9)
	tween.tween_callback(func() -> void:
		view.running = false
		view.facing = "down"
		view.queue_redraw())


func _see(dogs: Array) -> void:
	for dog: String in dogs:
		player.see("story:" + dog)
	app.save_now()


func _next_story(dog: String) -> void:
	_see([dog])
	var at := arrivals.find(dog) + 1
	if at < arrivals.size():
		_show_story(arrivals[at])
	else:
		_finish_stories()


func _skip() -> void:
	_see(arrivals)
	_finish_stories()


func _finish_stories() -> void:
	if args.has("stories"):
		if not _epilogues.is_empty():
			_show_epilogues_only()
		else:
			app.go("home")
	else:
		_show_rewards()


func _has_finale(entries: Array) -> bool:
	for entry: Dictionary in entries:
		if entry.get("id", "") == FINAL_EPILOGUE:
			return true
	return false


func _append_epilogues(parent: Control) -> void:
	_presented_epilogues.clear()
	for epilogue: Dictionary in _epilogues:
		var section := card(parent, UiTheme.GOLD)
		if epilogue.id == FINAL_EPILOGUE:
			# The closing scene resolves the campaign; the beacon belongs to stage 60.
			section.add_child(wrapped(OdLocale.text("Trái Đất an toàn"), 20, UiTheme.GOLD, true, true))
		elif epilogue.id == "vuon-den-sang":
			section.add_child(Lamps.badge(44,30))
			section.add_child(wrapped(OdLocale.text("Vườn đèn"),18,UiTheme.GOLD,true,true))
		elif epilogue.id == "loi-xom-mo-lai":
			var mark:=Control.new()
			mark.custom_minimum_size=Vector2(44,30)
			mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
			mark.draw.connect(func() -> void: Gate.draw_glyph(mark,mark.size*.5,9.,"open"))
			section.add_child(mark)
			section.add_child(wrapped(OdLocale.text("Lối xóm mở lại"),18,UiTheme.GOLD,true,true))
		elif epilogue.id == "bua-com-chung":
			var mark := Control.new()
			mark.custom_minimum_size=Vector2(44,30)
			mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
			mark.draw.connect(func() -> void: Supply.crate(mark,mark.size*.5,11.,1))
			section.add_child(mark)
			section.add_child(wrapped(OdLocale.text("Bữa cơm chung"),18,UiTheme.GOLD,true,true))
		else:
			var beacon := Beacon.new()
			beacon.custom_minimum_size = Vector2(0, 38)
			beacon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			section.add_child(beacon)
			section.add_child(wrapped(OdLocale.text("Chuyện tiếp theo"), 17, UiTheme.GOLD, true, true))
		section.add_child(wrapped(OdLocale.text(epilogue.text), 16, UiTheme.INK, false, true))
		_presented_epilogues.append(epilogue)


## Đóng ngay sau khi thắng trước khi đọc? Lần mở tới chỉ hiện chuyện, không phát thưởng lại.
func _show_epilogues_only() -> void:
	_clear()
	if app.unsaved != "":
		_show_unsaved()
		return
	frame(OdLocale.text("Kết thúc chiến dịch" if _has_finale(_epilogues) else "Chuyện tiếp theo"), true, false)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	_append_epilogues(body)
	if _presented_epilogues.is_empty():
		body.add_child(wrapped(OdLocale.text("Đã đọc chuyện."), 16, UiTheme.MUTED, false, true))
	home_button = primary(OdLocale.text("Về sân nhà" if _has_finale(_presented_epilogues) else "Về sân"), _continue_from_reward.bind("home", {}))


func _continue_from_reward(destination: String, parameters: Dictionary = {}) -> void:
	if not _presented_epilogues.is_empty():
		for epilogue: Dictionary in _presented_epilogues:
			player.see("epilogue:" + epilogue.id)
		if app.save_now() != OK:
			app.go("reward", args)
			return
	app.go(destination, parameters)


func _next_setup() -> void:
	# Re-check exact next and unlock at the moment the user taps, including save gate.
	if app.unsaved != "":
		app.go("reward", args)
		return
	# The previous Map route refreshes and persists the day (including Mây on day seven).
	# Never skip existing daily/rollback behavior when the date changed on this receipt.
	if str(app.today.call()) != String(player.state.day) or _next_setup_stage != int(player.state.claimed) + 1 \
			or _next_setup_stage > app.max_open_stage() or player.frontier_story_pending() \
			or not BattleScreen.has_campaign_setup_tip(Progression.stage_for_battle(_next_setup_stage)):
		_continue_from_reward("map", {"stage": Gate.default_stage(int(player.state.claimed),mini(int(player.state.claimed)+1,GameData.stage_count()))})
		return
	app.open_stage(_next_setup_stage)


func _show_rewards() -> void:
	_clear()
	skip_button = null
	map_button = null
	_next_setup_stage = 0
	_counts.clear()
	_rows.clear()
	wear_buttons.clear()
	# A story acknowledgement can fail to persist after initial successful reward save.
	if app.unsaved != "":
		_show_unsaved()
		return
	frame(OdLocale.text("Phần thưởng"), true, false)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	var rice := 0
	var stone := 0
	var shards := {}
	var items: Array = []
	var replay_only := true
	var capped := false
	for entry: Dictionary in results:
		var got: Dictionary = entry.reward
		replay_only = replay_only and not entry.first
		capped = capped or entry.reason == "cap"
		rice += int(got.get("rice", 0))
		stone += int(got.get("stone", 0))
		for id: String in got.get("shards", {}):
			shards[id] = int(shards.get(id, 0)) + int(got.shards[id])
		if got.get("item", "") != "":
			items.append(got)
	body.add_child(wrapped(OdLocale.text("Thắng màn %d!", _stage), 34, UiTheme.GOLD, true, true))
	_append_epilogues(body)
	var box := card(body, UiTheme.GOLD)
	if rice > 0:
		_count_line(box, rice, OdLocale.text(" cơm"), 24)
	if stone > 0:
		_count_line(box, stone, OdLocale.text(" đá rèn"), 24)
	for id: String in shards:
		_count_line(box, shards[id], OdLocale.text(" mảnh ") + player.dog_name(id), 18)
	for got: Dictionary in items:
		_item_reward(box, got.item, got.tier)
	if rice == 0 and capped:
		box.add_child(wrapped(OdLocale.text("Hôm nay đã hết lượt thưởng đánh lại."), 15, UiTheme.MUTED, false, true))
	for dog: String in arrivals:
		_rows.append(wrapped(OdLocale.text("%s đã về đàn.", GameData.dog(dog).name), 16, UiTheme.HP, true, true))
		box.add_child(_rows.back())
	var team := row(body, 0)
	team.alignment = BoxContainer.ALIGNMENT_CENTER
	var dancers: Array = []
	for id: String in player.state.team:
		var view := DogView.make(GameData.dog(id).art, 66, player.state.dogs[id].gear, "down")
		team.add_child(view)
		dancers.append(view)
	if _has_finale(_presented_epilogues):
		home_button = primary(OdLocale.text("Về sân nhà"), _continue_from_reward.bind("home", {}))
		_animate(dancers)
		return
	var goal := player.next_goal()
	var meal_closure:=_stage==90 and Gate.postlude_exists() and not replay_only
	if meal_closure:
		body.add_child(wrapped(Gate.tr2("Bữa cơm đã trọn. Lối xóm là chuyến tùy chọn.","The shared meal is complete. Neighborhood paths are optional."),14,UiTheme.MUTED,false,true))
	elif not (_stage==91 and Gate.postlude_exists() and not replay_only):
		body.add_child(wrapped(OdLocale.text("Kế tiếp: ") + YardDisplay.goal(player, goal) + ".", 14, UiTheme.MUTED, false, true))

	home_button = button(OdLocale.text("Về sân"), _continue_from_reward.bind("home", {}), 52)
	UiTheme.icon_only(home_button, "home", "Về sân")
	bar.add_child(home_button)
	if app.unlocked("level") and goal.dog != "" and goal.missing == 0:
		level_button = button(OdLocale.text("Lên cấp"), _continue_from_reward.bind("dog", {"dog": goal.dog}), 52)
		UiTheme.icon_only(level_button, "upgrade", "Lên cấp", 24)
		bar.add_child(level_button)
	var next: int = int(player.state.claimed) + 1
	if replay_only:
		primary(OdLocale.text("Bản đồ"), _continue_from_reward.bind("map", {"stage": _stage}))
	elif meal_closure:
		var label:=OdLocale.text("Về bản đồ")
		var forward:=primary(label,_continue_from_reward.bind("map",{"stage":90}))
		forward.accessibility_name=label
		forward.tooltip_text=label
	elif not capped and _presented_epilogues.is_empty() and not player.frontier_story_pending() \
			and next <= GameData.stage_count() and next <= app.max_open_stage() \
			and BattleScreen.has_campaign_setup_tip(Progression.stage_for_battle(next)):
		# Direct next setup only after an ordinary first-clear receipt, never auto-start.
		_next_setup_stage = next
		map_button = button(OdLocale.text("Bản đồ"), _continue_from_reward.bind("map", {"stage": next}), 52)
		UiTheme.icon_only(map_button, "map", "Bản đồ")
		bar.add_child(map_button)
		var forward := primary(OdLocale.text("Xếp cún · Màn %d", next), _next_setup)
		forward.add_theme_font_size_override("font_size", 15)
		forward.tooltip_text = forward.text + " · " + OdLocale.text(GameData.stage(next).name)
		forward.accessibility_name = forward.tooltip_text
	else:
		var complete := next > GameData.stage_count()
		var label := OdLocale.text("Về bản đồ" if complete else "Đi tiếp")
		var forward := primary(label, _continue_from_reward.bind("map", {"stage": mini(next, GameData.stage_count())}))
		if complete:
			forward.accessibility_name = label
			forward.tooltip_text = label
	_animate(dancers)


## Tên do người chơi đặt nằm ở đuôi, không bao giờ đi vào chuỗi định dạng.
func _count_line(box: Control, value: int, tail: String, font_size: int) -> void:
	var line := wrapped("+" + Player.group(value) + tail, font_size, UiTheme.INK, true, true)
	box.add_child(line)
	_rows.append(line)
	_counts.append([line, tail, value])


## Món mới: thuộc bộ nào, và "mặc luôn" khi có cún được lợi.
func _item_reward(box: Control, item: String, tier: int) -> void:
	var holder := VBoxContainer.new()
	box.add_child(holder)
	_rows.append(holder)
	var line := row(holder)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(gear_icon(item, 64))
	var data := GameData.item(item)
	var about := ""
	for entry: Dictionary in GameData.gear().sets:
		if entry.id == data.set:
			about = OdLocale.text("bộ ") + OdLocale.text(entry.name)
	line.add_child(UiTheme.label("%s\n%s" % [OdLocale.text(data.name), about], 16, UiTheme.INK, true))
	var wearer: String = Bag.best_wearer(player, item, tier)
	if wearer == "":
		return
	var node := button(OdLocale.text("Mặc luôn cho %s", player.dog_name(wearer)), func() -> void: pass)
	node.pressed.connect(func() -> void:
		if app.done(player.equip(wearer, data.slot, item, tier), "equip"):
			node.text = OdLocale.text("Đã mặc cho %s", player.dog_name(wearer))
			node.disabled = true)
	holder.add_child(node)
	wear_buttons[item] = node


## Lần lượt hiện từng dòng, số chạy lên, cả đội nhảy mừng. Chạm để xem ngay.
func _animate(dancers: Array) -> void:
	_reveal = create_tween().set_parallel(true)
	for i: int in _rows.size():
		_rows[i].modulate.a = 0.0
		_reveal.tween_property(_rows[i], "modulate:a", 1.0, BEAT).set_delay(BEAT * i)
	for i: int in _counts.size():
		var entry: Array = _counts[i]
		var at := _rows.find(entry[0])
		_reveal.tween_method(func(value: float) -> void: entry[0].text = "+" + Player.group(int(value)) + entry[1],
				0.0, float(entry[2]), 0.45).set_delay(BEAT * at)
	for i: int in dancers.size():
		var view: Control = dancers[i]
		view.pivot_offset = Vector2(33, 63)
		_reveal.tween_property(view, "scale", Vector2(1.0, 1.18), 0.12).set_delay(0.2 + 0.07 * i)
		_reveal.tween_property(view, "scale", Vector2.ONE, 0.14).set_delay(0.32 + 0.07 * i)


func revealing() -> bool:
	return _reveal != null and _reveal.is_valid() and _reveal.is_running()


func finish_reveal() -> void:
	if revealing():
		_reveal.custom_step(100.0)


func _input(event: InputEvent) -> void:
	var tapped: bool = event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed
	if tapped:
		finish_reveal()
