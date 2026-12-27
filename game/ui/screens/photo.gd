extends "res://ui/screens/screen.gd"
## Ảnh đàn: xếp đàn trên sân, hai kiểu dáng, lưu PNG hai khung vào user://photos.

const SHOT := Vector2i(320, 240)
const YARD := preload("res://assets/bg/san-nha.png")
const Photos := preload("res://ui/screens/local_photos.gd")
const PER_PAGE := 5

var pose: int = 0
var pose_button: Button
var path_label: Label
var saved_path: String = ""

var gallery_button: Button
var download_button: Button
var _holder: CenterContainer
var _controls: HBoxContainer
var _gallery: VBoxContainer
var _preview: TextureRect
var _names := PackedStringArray()
var _page: int = 0
var _in_gallery: bool = false
var _chosen: String = ""

func _photo_dir() -> String:
	return Photos.DIR

func _web() -> bool:
	return OS.has_feature("web")

var _stage: SubViewport
var _views: Array = []
var _timer: float = 0.0
var _frame: int = 0
var _busy: bool = false


func build() -> void:
	frame("Ảnh đàn")
	_holder = CenterContainer.new()
	body.add_child(_holder)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiTheme.panel_box(UiTheme.INK, UiTheme.GOLD))
	_holder.add_child(box)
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
	_controls = row(body)
	_controls.add_child(pose_button)
	gallery_button = button("Ảnh đã lưu", _open_gallery)
	gallery_button.name = "OpenLocalPhotos"
	gallery_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls.add_child(gallery_button)
	_gallery = VBoxContainer.new()
	_gallery.add_theme_constant_override("separation", 6)
	body.add_child(_gallery)
	_gallery.hide()
	_preview = TextureRect.new()
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.custom_minimum_size = Vector2(0, 188)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_preview)
	_preview.hide()
	path_label = wrapped("Ảnh được lưu trong máy, không gửi đi đâu.", 13, UiTheme.MUTED, false, true)
	body.add_child(path_label)
	UiTheme.decorate(primary("Chụp ảnh", _shoot), "camera", 24)
	download_button = button("Tải PNG", _download)
	download_button.name = "DownloadPhotoPNG"
	download_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	download_button.clip_text = true
	UiTheme.decorate(download_button, "download", 22)
	bar.add_child(download_button)
	for action: Button in [back_button, pose_button, gallery_button, primary_button, download_button]:
		action.focus_mode = Control.FOCUS_ALL
	_refresh_download()


func _input(event: InputEvent) -> void:
	# Main maps Enter to the primary CTA; when tabbing, activate the focused Photo control.
	if app == null or not is_visible_in_tree() or app.overlay != null or not event.is_action_pressed("ui_accept"):
		return
	var control := get_viewport().gui_get_focus_owner() as Button
	if control != null and is_ancestor_of(control) and control.is_visible_in_tree() and not control.disabled:
		get_viewport().set_input_as_handled()
		control.pressed.emit()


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
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	return Vector2(left + step * (i % per_row), SHOT.y - 96.0 - line * (42.0 if count > 12 else 56.0))


## Hai khung nhấp nhẹ để xem trước.
func _process(delta: float) -> void:
	if _busy or _in_gallery:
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
	var path := Photos.save(strip, _photo_dir())
	_busy = false
	if path.is_empty():
		app.show_toast("Không lưu được ảnh.")
		return
	saved_path = path
	_chosen = path.get_file()
	_refresh_download()
	path_label.text = OdLocale.text("Đã lưu trong trình duyệt. Bấm Tải PNG để lấy ảnh.") if _web() else OdLocale.text("Đã lưu: ") + ProjectSettings.globalize_path(path)
	app.show_toast("Đã lưu ảnh đàn.")


func _refresh_download() -> void:
	download_button.visible = _web() and not _chosen.is_empty()
	download_button.disabled = _chosen.is_empty()


func _open_gallery() -> void:
	if _busy:
		return
	# Shared by in-game players on this device: never scan or show on entry.
	_in_gallery = true
	_chosen = ""
	_names = Photos.names(_photo_dir())
	_page = 0
	_holder.hide()
	_controls.hide()
	primary_button.hide()
	_gallery.show()
	path_label.text = OdLocale.text("Ảnh ở thiết bị này, không có bản trên máy chủ.")
	_refresh_download()
	_show_page()
	back_button.grab_focus()


func _show_page() -> void:
	for child: Node in _gallery.get_children():
		_gallery.remove_child(child)
		child.queue_free()
	_gallery.add_child(wrapped("Ảnh đã lưu", 17, UiTheme.INK, true))
	if _names.is_empty():
		_gallery.add_child(wrapped("Không tìm thấy ảnh nào ở thiết bị này.", 15))
	else:
		for i in range(_page * PER_PAGE, mini(_names.size(), (_page + 1) * PER_PAGE)):
			var name := _names[i]
			var pick := button(Photos.caption(name), _select_photo.bind(name))
			pick.focus_mode = Control.FOCUS_ALL
			pick.tooltip_text = name
			pick.accessibility_name = name
			pick.set_meta("photo_name", name)
			UiTheme.set_gold(pick, _chosen == name)
			_gallery.add_child(pick)
		if _names.size() > PER_PAGE:
			var pager := row(_gallery)
			for step: int in [-1, 1]:
				var b := button("Trước" if step < 0 else "Sau", _page_by.bind(step))
				b.focus_mode = Control.FOCUS_ALL
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.disabled = (_page == 0) if step < 0 else ((_page + 1) * PER_PAGE >= _names.size())
				pager.add_child(b)


func _page_by(step: int) -> void:
	_page = clampi(_page + step, 0, maxi(0, ceili(float(_names.size()) / PER_PAGE) - 1))
	_chosen = ""
	_preview.texture = null
	_preview.hide()
	path_label.text = OdLocale.text("Ảnh ở thiết bị này, không có bản trên máy chủ.")
	_refresh_download()
	_show_page()


func _select_photo(name: String) -> void:
	if not _in_gallery:
		return
	var photo := Photos.read(name, _photo_dir())
	if photo.is_empty():
		_unavailable()
		return
	_chosen = name
	_preview.texture = ImageTexture.create_from_image(photo.image)
	_preview.show()
	path_label.text = name if _web() else ProjectSettings.globalize_path(_photo_dir().path_join(name))
	_refresh_download()
	_show_page()
	if download_button.visible:
		download_button.grab_focus()


func _unavailable() -> void:
	_chosen = ""
	_preview.texture = null
	_preview.hide()
	path_label.text = OdLocale.text("Ảnh không còn trên thiết bị này hoặc không đọc được.")
	_refresh_download()
	if _in_gallery:
		_names = Photos.names(_photo_dir())
		_page = 0
		_show_page()


func _download() -> void:
	if not _web() or _chosen.is_empty():
		return
	# This must be synchronous, on a SEPARATE user gesture after the rendered capture.
	# The browser owns its download UI; requesting it does not prove the file was written.
	var photo := Photos.read(_chosen, _photo_dir())
	if photo.is_empty():
		_unavailable()
		return
	_send_png(photo.bytes, _chosen)
	path_label.text = OdLocale.text("Đã yêu cầu tải PNG. Kiểm tra mục Tệp đã tải xuống.")


func _send_png(bytes: PackedByteArray, name: String) -> void:
	JavaScriptBridge.download_buffer(bytes, name, "image/png")


func back() -> void:
	if not _in_gallery:
		super.back()
		return
	_in_gallery = false
	_chosen = saved_path.get_file()
	_names.clear()
	_gallery.hide()
	for node: Node in _gallery.get_children():
		_gallery.remove_child(node)
		node.queue_free()
	_preview.texture = null
	_preview.hide()
	_holder.show()
	_controls.show()
	primary_button.show()
	path_label.text = OdLocale.text("Ảnh được lưu trong máy, không gửi đi đâu.")
	_refresh_download()
	gallery_button.grab_focus()
