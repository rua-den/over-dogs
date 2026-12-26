extends Button
## Một cún đi lại trong sân. Chạm vào thì làm trò đúng tập tính của nó.

signal spoke(dog: Button)

const DogView := preload("res://ui/screens/dog_view.gd")
const UiTheme := preload("res://ui/ui_theme.gd")
const SIDE := 100.0
const SAY := {
	"vang": "Có mình đây!", "muc": "Gom cả đàn nào!", "tuyet": "Ôm cái nào…",
	"milo": "Ngoạm!", "lap": "Đào đào…", "xoay": "Vồ!",
	"bap": "Gâu gâu!", "dau": "Hít hít…", "xu": "Xoay một vòng!",
	"may": "Auuuu!", "bao": "Khò… khò…", "bong": "Vèo vèo!",
}

var dog_id: String = ""
var view: Control
var area := Rect2()
## Đang diễn trò thì không đi lang thang.
var busy: bool = false
var wander: bool = true

var _target := Vector2.ZERO
var _wait: float = 0.0
var _bubble: Label


func setup(id: String, worn: Dictionary) -> void:
	dog_id = id
	flat = true
	focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size
	view = DogView.make(GameData.dog(id).art, SIDE, worn, "down")
	view.pivot_offset = Vector2(SIDE / 2, SIDE * 0.96)
	add_child(view)
	_bubble = UiTheme.label("", 14, UiTheme.PRIMARY_INK, true)
	_bubble.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.PRIMARY))
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	add_child(_bubble)
	_wait = randf_range(0.3, 2.5)


func place(rect: Rect2, at: Vector2) -> void:
	area = rect
	position = at.clamp(rect.position, rect.end - size)
	_target = position


## Giữ vị trí và đích của cún nếu vẫn hợp lệ khi HUD đổi kích thước.
func fit_area(rect: Rect2) -> void:
	area = rect
	_move_inside(position)
	_target = _target.clamp(area.position, area.end - size)


func _move_inside(at: Vector2) -> void:
	position = at.clamp(area.position, area.end - size)


func nudge(by: Vector2) -> void:
	if area.size != Vector2.ZERO:
		position = (position + by).clamp(area.position, area.end - size)


func hush() -> void:
	_bubble.visible = false


func _process(delta: float) -> void:
	if busy or not wander or area.size == Vector2.ZERO:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	if position.distance_to(_target) < 2.0:
		if view.running:
			_stand(true)
			_wait = randf_range(0.8, 3.5)
		else:
			_target = area.position + Vector2(randf(), randf()) * (area.size - size)
			run_toward(_target)
		return
	position = position.move_toward(_target, 34.0 * delta)


func run_toward(at: Vector2) -> void:
	var way := at - position
	if absf(way.x) > absf(way.y):
		view.facing = "right" if way.x > 0 else "left"
	else:
		view.facing = "down" if way.y > 0 else "up"
	view.running = true
	view.queue_redraw()


func _stand(keep_facing: bool = false) -> void:
	view.running = false
	# Keep the same RNG draw for wander timing. Only a trick turns to the audience.
	var audience_facing: String = ["down", "left", "right"].pick_random()
	if not keep_facing:
		view.facing = audience_facing
	view.queue_redraw()


func say(text: String) -> void:
	_bubble.text = text
	_bubble.visible = true
	_bubble.reset_size()
	spoke.emit(self)
	# Trên đầu chính con đang nói, không lọt ra ngoài màn.
	var x := clampf((size.x - _bubble.size.x) / 2.0, 4.0 - position.x, area.end.x + 10.0 - position.x - _bubble.size.x)
	_bubble.position = Vector2(x, -6)


## Trò nhỏ ứng với chiêu trong trận. others: các cún còn lại trong sân.
func react(others: Array) -> void:
	if busy:
		return
	busy = true
	say(OdLocale.text(SAY.get(dog_id, "Gâu!")))
	_stand()
	var home := position
	var tween := create_tween()
	match dog_id:
		"lap":
			for i: int in 3:
				tween.tween_property(view, "scale", Vector2(1.1, 0.35), 0.18)
				tween.tween_property(view, "scale", Vector2(1.0, 0.6), 0.14)
			tween.tween_property(view, "scale", Vector2.ONE, 0.2)
		"bao", "tuyet":
			view.facing = "down"
			for i: int in 2:
				tween.tween_property(view, "scale", Vector2(1.14, 0.72), 0.6)
				tween.tween_property(view, "scale", Vector2(1.04, 0.84), 0.5)
			tween.tween_property(view, "scale", Vector2.ONE, 0.2)
		"muc":
			# Chạy vòng quanh cả đàn.
			var centre := _centre(others)
			view.running = true
			var reach := maxf(70.0, centre.distance_to(position))
			var from := (position - centre).angle()
			var previous := position
			for i: int in range(1, 13):
				var at: Vector2 = centre + Vector2.from_angle(from + TAU * i / 12.0) * reach
				at = at.clamp(area.position, area.end - size)
				tween.tween_callback(run_toward.bind(at))
				tween.tween_method(_move_inside, previous, at, 0.14)
				previous = at
			tween.tween_method(_move_inside, previous, home, 0.2)
		"xu":
			for face: String in ["left", "up", "right", "down", "left", "up", "right", "down"]:
				tween.tween_callback(func() -> void:
					view.facing = face
					view.queue_redraw())
				tween.tween_interval(0.12)
		"xoay", "milo":
			view.facing = "right"
			tween.tween_property(view, "position", Vector2(26, -34), 0.16).set_ease(Tween.EASE_OUT)
			tween.tween_property(view, "position", Vector2(40, 0), 0.14).set_ease(Tween.EASE_IN)
			tween.tween_property(view, "position", Vector2.ZERO, 0.25)
		"bong", "vang":
			var friend := position
			if not others.is_empty():
				friend = others.pick_random().position
			var at := Vector2(area.end.x - size.x if position.x < area.get_center().x else area.position.x, position.y)
			if dog_id == "vang" and not others.is_empty():
				at = (friend + Vector2(36, 8)).clamp(area.position, area.end - size)
			tween.tween_callback(run_toward.bind(at))
			tween.tween_method(_move_inside, home, at, 0.35)
			tween.tween_callback(_stand)
			tween.tween_interval(0.4)
			tween.tween_callback(run_toward.bind(home))
			tween.tween_method(_move_inside, at, home, 0.45)
		_:
			# Sủa hoặc hú: nhún người; hú thì cả đàn nhảy theo.
			for i: int in 2:
				tween.tween_property(view, "scale", Vector2(0.92, 1.14), 0.14)
				tween.tween_property(view, "scale", Vector2.ONE, 0.16)
			if dog_id == "may":
				for other: Node in others:
					other.hop()
	tween.tween_interval(0.5)
	tween.tween_callback(_calm)


func hop() -> void:
	if busy:
		return
	var tween := create_tween()
	tween.tween_property(view, "position", Vector2(0, -14), 0.15)
	tween.tween_property(view, "position", Vector2.ZERO, 0.18)


func _centre(others: Array) -> Vector2:
	var total := Vector2.ZERO
	for other: Node in others:
		total += other.position
	return total / others.size() if not others.is_empty() else area.get_center() - size / 2.0


func _calm() -> void:
	busy = false
	view.scale = Vector2.ONE
	view.position = Vector2.ZERO
	_bubble.visible = false
	_stand()
	_target = position
	_wait = randf_range(1.0, 2.5)
