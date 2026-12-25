extends SceneTree
## Safely exercise production Photo controls with isolated storage and a test browser callback.
const Photos := preload("res://ui/screens/local_photos.gd")
const SAMPLE := "dan-2026-12-25-093707.png"

class PhotoHarness extends "res://ui/screens/photo.gd":
	var local_dir: String
	var requests: Array = []
	func _web() -> bool: return true
	func _photo_dir() -> String: return local_dir
	func _send_png(bytes: PackedByteArray, name: String) -> void: requests.append([bytes, name])

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL Photo PNG: ", label)

func wait_ui() -> void:
	for i in 4: await process_frame

func _run() -> void:
	var test_dir := "user://test-photo-download-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(test_dir)
	var main: Control = preload("res://ui/main.tscn").instantiate()
	main.save_directory = test_dir.path_join("player")
	main.playtest_enabled = false
	root.size = Vector2i(320,568)
	root.add_child(main)
	await wait_ui()
	var save_before: Dictionary = main.player.state.duplicate(true)
	main.go("photo")
	await wait_ui()
	check(main.screen.gallery_button.visible and not main.screen.download_button.visible, "native photo entry is unchanged and no unsolicited download")
	main.screen.hide()
	var page := PhotoHarness.new()
	page.local_dir = test_dir
	var img := Image.create_empty(336,504,false,Image.FORMAT_RGBA8)
	img.fill(Color.CORAL)
	img.fill_rect(Rect2i(7,8,313,200), Color.AQUA)
	check(img.save_png(test_dir.path_join(SAMPLE)) == OK, "write genuine legacy strip fixture")
	var collision := "dan-2026-12-25-093707-001.png"
	img.save_png(test_dir.path_join(collision))
	check(Photos.names(test_dir)[0]==collision, "same-second captures ordered by newest suffix")
	DirAccess.remove_absolute(test_dir.path_join(collision))
	var raw := FileAccess.get_file_as_bytes(test_dir.path_join(SAMPLE))
	check(Photos.read(SAMPLE,test_dir).bytes == raw, "legacy exact PNG decoded")
	var bad := "dan-2026-12-25-093708.png"
	var file := FileAccess.open(test_dir.path_join(bad), FileAccess.WRITE)
	file.store_string("not a PNG")
	file.close()
	check(Photos.read(bad,test_dir).is_empty() and Photos.read("../"+SAMPLE,test_dir).is_empty(), "invalid PNG and traversal rejected")
	check(Photos.read("dan-2028-01-01-000000.png",test_dir).is_empty(), "missing PNG rejected")
	var too_small := Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
	too_small.save_png(test_dir.path_join(bad))
	check(Photos.read(bad,test_dir).is_empty() and Photos.save(too_small,test_dir).is_empty(), "invalid dimensions rejected")
	DirAccess.remove_absolute(test_dir.path_join(bad))
	for i in 5:
		img.save_png(test_dir.path_join("dan-2026-12-24-00000%d.png"%i))
	main._host.add_child(page)
	page.setup(main,{})
	await wait_ui()
	check(page._names.is_empty() and page._chosen=="" and not page._preview.visible and not page.download_button.visible, "no enumeration, preview, or download on entry")
	page.gallery_button.pressed.emit()
	await wait_ui()
	check(page._names.size()==6 and page._names[0]==SAMPLE and page._chosen=="", "saved gallery shows latest first but does not choose a photo")
	var picks := 0
	for b: Button in page._gallery.find_children("*","Button",true,false):
		if b.has_meta("photo_name"): picks+=1
	check(picks==5 and not page.download_button.visible,"five entries per page and no download until selection")
	page._page_by(1)
	check(page._page==1 and page._chosen=="","next page")
	page._page_by(-1)
	for b: Button in page._gallery.find_children("*","Button",true,false):
		if b.get_meta("photo_name","")==SAMPLE: b.pressed.emit(); break
	await wait_ui()
	check(page._preview.visible and page._preview.texture.get_size()==Vector2(336,504) and page.download_button.visible and page.requests.is_empty(), "select legacy exact image; no premature download")
	var enter := InputEventAction.new()
	enter.action = "ui_accept"
	enter.pressed = true
	root.push_input(enter)
	await wait_ui()
	check(page.requests.size()==1 and page.requests[0]==[raw,SAMPLE], "click requests exact prior filename and byte stream")
	check("tải PNG" in page.path_label.text or "download" in page.path_label.text.to_lower(),"request status, not an OS save claim")
	DirAccess.remove_absolute(test_dir.path_join(SAMPLE))
	page.download_button.pressed.emit()
	check(page.requests.size()==1 and not page.download_button.visible and page._chosen.is_empty() and not page._preview.visible,"deleted after selection -> no stale export")
	page.back()
	page.primary_button.pressed.emit()
	await wait_ui()
	var fresh := page.saved_path
	check(FileAccess.file_exists(fresh) and page.download_button.visible and page.requests.size()==1, "captured strip saved locally; callback waits for its own user gesture")
	page.download_button.pressed.emit()
	check(page.requests.size()==2 and page.requests[1]==[FileAccess.get_file_as_bytes(fresh),fresh.get_file()], "new capture downloaded unchanged")
	var dup := Photos.save(img,test_dir)
	check(dup!=fresh and not dup.is_empty() and FileAccess.file_exists(fresh), "rapid captures preserve older files")
	var old_locale := OdLocale.language
	var old_path := OdLocale.preference_path
	OdLocale.preference_path = test_dir.path_join("lang.cfg")
	OdLocale.change("en")
	check(OdLocale.text("Ảnh đã lưu")=="Saved photos" and OdLocale.text("Tải PNG")=="Download PNG","English gallery and download actions mapped")
	OdLocale.change(old_locale)
	OdLocale.preference_path = old_path
	check(main.player.state==save_before,"no player save/economy mutation")
	main.queue_free()
	await wait_ui()
	print("%s photo_download: %d/%d checks; callback intercepted (not browser Downloads); no headless artwork claim" % ["PASS" if failures==0 else "FAIL",checks-failures,checks])
	quit(1 if failures else 0)
