extends SceneTree
## Actual fresh Intro pointer routes: short physical viewport and duplicate presses.
const MAIN := preload("res://ui/main.tscn")
var app: Control
var checks := 0
var failures := 0
var context := ""
var touch := false
var min_physical := 999.0
func _initialize() -> void: run.call_deferred()
func ck(ok: bool, why: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL intro guard ",context," ",why)
	return ok
func frames(n: int = 4) -> void:
	for i: int in n: await process_frame
func pointer(at: Vector2) -> void:
	if touch:
		var tap := InputEventScreenTouch.new()
		tap.index = 0
		tap.position = root.get_final_transform() * at
		tap.pressed = true
		Input.parse_input_event(tap)
		await frames(1)
		tap = tap.duplicate()
		tap.pressed = false
		Input.parse_input_event(tap)
		await frames(1)
	else:
		var tap := InputEventMouseButton.new()
		tap.position = at
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		root.push_input(tap,true)
		tap = tap.duplicate()
		tap.pressed = false
		root.push_input(tap,true)
		await frames(1)
func accept() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.physical_keycode = KEY_ENTER
	e.pressed = true
	root.push_input(e,true)
	e = e.duplicate()
	e.pressed = false
	root.push_input(e,true)
	await frames(1)
func scroll_for(c: Control) -> ScrollContainer:
	var node := c.get_parent()
	while node != null:
		if node is ScrollContainer: return node
		node = node.get_parent()
	return null
func reveal(c: Control) -> bool:
	if not ck(is_instance_valid(c),"current control exists"):return false
	var scroll := scroll_for(c)
	if scroll != null: scroll.ensure_control_visible(c)
	await frames()
	var rect := c.get_global_rect()
	# ScrollContainer clipping, not only root rectangle.
	var clip := scroll.get_global_rect().intersection(root.get_visible_rect()) if scroll != null else root.get_visible_rect()
	var px := (root.get_final_transform()*rect).size.abs()
	min_physical = minf(min_physical,minf(px.x,px.y))
	ck(px.x >=44.0 and px.y >=44.0,"physical target "+str(px)+" "+str(c.get("text")))
	ck(clip.grow(0.75).encloses(rect),"whole control reachable "+str(rect)+" within "+str(clip))
	return clip.has_point(rect.get_center())
func tap(c: Control) -> bool:
	if not await reveal(c): return false
	await pointer(c.get_global_rect().get_center())
	await frames()
	return true
func actual_scroll(scroll: ScrollContainer) -> void:
	# Same input path players use: wheel or a full smoothed touch drag.
	var area := scroll.get_global_rect()
	var before := scroll.scroll_vertical
	if touch:
		var trans := root.get_final_transform()
		var from := trans * Vector2(area.get_center().x, area.position.y + area.size.y * .74)
		var to := trans * Vector2(area.get_center().x, area.position.y + area.size.y * .24)
		var down := InputEventScreenTouch.new()
		down.position = from
		down.index = 0
		down.pressed = true
		Input.parse_input_event(down)
		await frames(1)
		var last := from
		for i: int in range(1, 9):
			var next := from.lerp(to, float(i)/8.0)
			var drag := InputEventScreenDrag.new()
			drag.index = 0
			drag.position = next
			drag.relative = next-last
			drag.screen_relative = next-last
			Input.parse_input_event(drag)
			last = next
			await frames(1)
		down = down.duplicate()
		down.position = to
		down.pressed = false
		Input.parse_input_event(down)
	else:
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.position = area.get_center()
		wheel.pressed = true
		root.push_input(wheel, true)
		wheel = wheel.duplicate()
		wheel.pressed = false
		root.push_input(wheel, true)
	await frames()
	ck(scroll.scroll_vertical > before, "actual user scroll moves overflow")
	# Drag may continue inertially; wait for native scroll to settle.
	await create_timer(.35).timeout
	ck(app.screen_name=="intro" and app.screen.step==0 and app.player.state.name=="",
		"scroll never accidentally adopts")
func unlock(c: Button) -> bool:
	var until := Time.get_ticks_msec()+1000
	while is_instance_valid(c) and c.disabled and Time.get_ticks_msec()<until:
		await process_frame
	return ck(is_instance_valid(c) and not c.disabled,"deliberate CTA reenabled without forced time")
func route(px: Vector2i, lang: String, starter: String) -> void:
	context = "%s %s %s %s"%[px,lang,starter,"touch" if touch else "mouse"]
	root.size=px
	await frames()
	OdLocale.preference_path="user://intro_guard_%d_%s.cfg"%[OS.get_process_id(),context.sha256_text()]
	OdLocale.change(lang)
	var path := "user://intro_guard_%d_%s"%[OS.get_process_id(),context.sha256_text()]
	ck(not DirAccess.dir_exists_absolute(path),"fresh profile")
	app=MAIN.instantiate()
	app.save_directory=path
	app.playtest_enabled=false
	app.bench_enabled=false
	root.add_child(app)
	await frames(6)
	if not ck(app.screen_name=="intro" and app.screen.step==0,"fresh Intro"):return
	var scroller := scroll_for(app.screen.primary_button)
	if px.y<=380:
		if ck(scroller != null and scroller.get_v_scroll_bar().max_value > scroller.get_v_scroll_bar().page, "short Intro has real overflow scroll"):
			await actual_scroll(scroller)
	for control: Control in [app.screen.language_buttons.vi, app.screen.language_buttons.en, app.screen._choices.vang, app.screen._choices.bap, app.screen._choices.milo, app.screen.name_edit, app.screen.primary_button]:
		await reveal(control)
	if not await tap(app.screen._choices[starter]):return
	if not await reveal(app.screen.primary_button):return
	var at: Vector2 = app.screen.primary_button.get_global_rect().get_center()
	var t0 := Time.get_ticks_msec()
	await pointer(at)
	if not ck(app.screen_name=="intro" and app.screen.step==1,"Adopt reaches hungry step only"):return
	ck(app.screen.primary_button.disabled,"new feed CTA immediately disabled")
	# Same physical spot as first press, then actual current CTA even if layout
	# changed. Enter during the guard must also not acknowledge new beat.
	await pointer(at)
	if app.screen_name=="intro" and app.screen.step==1:
		await pointer(app.screen.primary_button.get_global_rect().get_center())
		await accept()
	var elapsed := Time.get_ticks_msec()-t0
	print("GUARD adopt ",context," elapsed_ms=",elapsed," step=",app.screen.step if app.screen_name=="intro" else app.screen_name)
	if not ck(app.screen_name=="intro" and app.screen.step==1 and not app.player.state.seen.has("fed"),"duplicate adopt never auto-feeds"):return
	if not await unlock(app.screen.primary_button):return
	var clip := scroll_for(app.screen.primary_button)
	ck(clip != null and clip.get_global_rect().grow(0.75).encloses(app.screen.primary_button.get_global_rect()),"new Feed auto-revealed by actual UI without test scroll")
	# Feed is separately deliberate. It must not also enter the map.
	if not await reveal(app.screen.primary_button):return
	at=app.screen.primary_button.get_global_rect().get_center()
	t0=Time.get_ticks_msec()
	await pointer(at)
	if not ck(app.screen_name=="intro" and app.screen.step==2,"Feed reaches lesson prompt only"):return
	ck(app.screen.primary_button.disabled,"new lesson CTA immediately disabled")
	await pointer(at)
	if app.screen_name=="intro" and app.screen.step==2:
		await pointer(app.screen.primary_button.get_global_rect().get_center())
		await accept()
	elapsed=Time.get_ticks_msec()-t0
	print("GUARD feed ",context," elapsed_ms=",elapsed," step=",app.screen.step if app.screen_name=="intro" else app.screen_name)
	if not ck(app.screen_name=="intro" and app.screen.step==2 and app.player.state.seen.count("fed")==1,"duplicate feed never auto-enters map"):return
	if not await unlock(app.screen.primary_button):return
	clip = scroll_for(app.screen.primary_button)
	ck(clip != null and clip.get_global_rect().grow(0.75).encloses(app.screen.primary_button.get_global_rect()),"new Learn auto-revealed by actual UI without test scroll")
	if not await reveal(app.screen.primary_button):return
	if touch: await pointer(app.screen.primary_button.get_global_rect().get_center())
	else: await accept()
	await frames()
	ck(app.screen_name=="map" and app.screen.lesson and app.player.state.claimed==0,"deliberate tap or Enter enters normal lesson")
	var state:=SaveStore.new(path).load_state()
	ck(state.player.starter==starter and state.player.seen.count("fed")==1 and state.player.claimed==0,"same durable progression, no receipt")
func run() -> void:
	for px: Vector2i in [Vector2i(320,300), Vector2i(320,380), Vector2i(480,320), Vector2i(320,568)]:
		for lang: String in ["vi","en"]:
			for id: String in Player.STARTERS:
				touch=id!="vang"
				await route(px,lang,id)
				if is_instance_valid(app):app.free();app=null;await frames()
	print("INTRO_GUARD min_target_px=",min_physical," ",checks-failures,"/",checks)
	print("PASS intro input guard" if failures==0 else "FAIL intro input guard "+str(failures))
	quit(0 if failures==0 else 1)
