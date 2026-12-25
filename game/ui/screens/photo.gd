extends "res://ui/screens/screen.gd"
## Ảnh đàn: xếp đàn trên sân, hai kiểu dáng, lưu PNG hai khung vào user://photos.

const SHOT := Vector2i(320, 240)
const YARD := preload("res://assets/bg/san-nha.png")
const PHOTO_DIR := "user://photos"

var pose: int = 0
var pose_button: Button
var path_label: Label
var saved_path: String = ""

var _stage: SubViewport
var _views: Array = []
var _timer: float = 0.0
var _frame: int = 0
var _busy: bool = false


func build() -> void:
	frame("Ảnh đàn")
	var holder := CenterContainer.new()
	body.add_child(holder)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiTheme.panel_box(UiTheme.INK, UiTheme.GOLD))
	holder.add_child(box)
	var container := SubViewportContainer.new()
	container.custom_minimum_size = Vector2(SHOT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(container)
	_stage = SubViewport.new()
	_stage.size = SHOT
	_stage.transparent_bg = false
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_stage.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	container.add_child(_stage)
	_arrange()
	pose_button = button("Đổi dáng", func() -> void:
		pose = (pose + 1) % 3
		_arrange())
	UiTheme.icon_only(pose_button, "pose", "Đổi dáng")
	body.add_child(pose_button)
	path_label = wrapped("Ảnh được lưu trong máy, không gửi đi đâu.", 13, UiTheme.MUTED, false, true)
	body.add_child(path_label)
	UiTheme.decorate(primary("Chụp ảnh", _shoot), "camera", 28)


func _arrange() -> void:
	for node: Node in _stage.get_children():
		_stage.remove_child(node)
		node.queue_free()
	_views.clear()
	var ground := TextureRect.new()
	var crop := AtlasTexture.new()
	crop.atlas = YARD
	crop.region = Rect2(0, 60, YARD.get_width(), YARD.get_width() * 0.75)
	ground.texture = crop
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.size = Vector2(SHOT)
	_stage.add_child(ground)
	# Đội đang ra trận đứng trước.
	var ids: Array = player.state.team.duplicate()
	for id: String in player.state.dogs:
		if not id in ids:
			ids.append(id)
	for i: int in ids.size():
		var facing: String = ["down", ["left", "right"][i % 2], "right"][pose]
		var view := DogView.make(GameData.dog(ids[i]).art, 86, player.state.dogs[ids[i]].gear, facing)
		view.animate = false
		view.frame_offset = (i + _frame) % 2
		view.position = _spot(i, ids.size())
		_stage.add_child(view)
		_views.append(view)
	_views.sort_custom(func(a: Control, b: Control) -> bool: return a.position.y < b.position.y)
	for view: Control in _views:
		_stage.move_child(view, -1)
	var caption := UiTheme.label(OdLocale.text("Đàn %s", player.dog_name(player.starter_id())), 16, UiTheme.GOLD_INK, true)
	caption.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.GOLD))
	caption.position = Vector2(8, 8)
	_stage.add_child(caption)


func _spot(i: int, count: int) -> Vector2:
	var per_row := mini(count, 4)
	@warning_ignore("integer_division")
	var line := i / per_row
	var in_line := mini(count - line * per_row, per_row)
	var step := 74.0
	var left := (SHOT.x - step * in_line) / 2.0 - 6.0
	return Vector2(left + step * (i % per_row), SHOT.y - 96.0 - line * 56.0)


## Hai khung nhấp nhẹ để xem trước.
func _process(delta: float) -> void:
	if _busy:
		return
	_timer += delta
	if _timer < 0.6:
		return
	_timer = 0.0
	_frame = 1 - _frame
	for i: int in _views.size():
		_views[i].frame_offset = (i + _frame) % 2
		_views[i].queue_redraw()


func _grab(frame_index: int) -> Image:
	for i: int in _views.size():
		_views[i].frame_offset = (i + frame_index) % 2
		_views[i].queue_redraw()
	if DisplayServer.get_name() == "headless":
		# Không có card đồ họa: ảnh trống cùng cỡ để luồng vẫn chạy được.
		return Image.create_empty(SHOT.x, SHOT.y, false, Image.FORMAT_RGBA8)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := _stage.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _shoot() -> void:
	if _busy:
		return
	_busy = true
	var strip := Image.create_empty(SHOT.x + 16, SHOT.y * 2 + 24, false, Image.FORMAT_RGBA8)
	strip.fill(UiTheme.INK)
	for index: int in 2:
		var shot: Image = await _grab(index)
		strip.blit_rect(shot, Rect2i(Vector2i.ZERO, SHOT), Vector2i(8, 8 + index * (SHOT.y + 8)))
	DirAccess.make_dir_recursive_absolute(PHOTO_DIR)
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")
	var path := PHOTO_DIR.path_join("dan-%s.png" % stamp)
	var error := strip.save_png(path)
	_busy = false
	if error != OK:
		app.show_toast("Không lưu được ảnh.")
		return
	saved_path = path
	path_label.text = OdLocale.text("Đã lưu: ") + ProjectSettings.globalize_path(path)
	app.show_toast("Đã lưu ảnh đàn.")
