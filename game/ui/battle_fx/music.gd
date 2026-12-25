extends AudioStreamPlayer
## Nhạc trận. Cả game chỉ có một bộ phát, treo ở gốc cây nên còn kịp tắt dần khi rời trận.
## Cài đặt âm thanh: màn gốc tắt bus Master; Sfx.volume = 0 cũng tắt.

const Sfx := preload("res://ui/battle_fx/sfx.gd")
const TRACK: AudioStreamOggVorbis = preload("res://assets/audio/battle.ogg")
## RMS đo được của battle.ogg ngang các tiếng báo, nên đặt thấp hơn trần tiếng báo (-9 dB).
const LEVEL_DB := -13.0
const SILENT_DB := -50.0
const FADE_IN := 0.5
const FADE_OUT := 0.35

## Bộ phát duy nhất (kiểu AudioStreamPlayer) và màn đang giữ nó.
static var current: AudioStreamPlayer
static var holder: int = 0

var _tween: Tween


## Phát (hoặc giữ nguyên nếu đang phát) cho màn `owner_node`.
static func begin(owner_node: Node) -> void:
	if not owner_node.is_inside_tree():
		return
	holder = owner_node.get_instance_id()
	if not is_instance_valid(current):
		current = (load("res://ui/battle_fx/music.gd") as GDScript).new()
		current.name = "BattleMusic"
		owner_node.get_tree().root.add_child.call_deferred(current)
	else:
		current.fade_in()


## Tắt dần. Màn cũ bị gỡ sau khi màn mới đã mở thì không được tắt nhạc của màn mới.
static func end(owner_node: Node) -> void:
	if holder != owner_node.get_instance_id():
		return
	holder = 0
	if is_instance_valid(current):
		current.fade_out()


func _ready() -> void:
	var track: AudioStreamOggVorbis = TRACK
	track.loop = true
	stream = track
	# Rời trận ngay trong khung mở màn thì thôi, khỏi phát.
	if holder != 0:
		fade_in()


func fade_in() -> void:
	if not is_inside_tree() or Sfx.volume <= 0.0:
		return
	if not playing:
		volume_db = SILENT_DB
		play()
	_fade(LEVEL_DB + linear_to_db(clampf(Sfx.volume, 0.0, 1.0)), FADE_IN)


func fade_out() -> void:
	if not is_inside_tree() or not playing:
		return
	_fade(SILENT_DB, FADE_OUT)
	_tween.tween_callback(stop)


func _fade(to_db: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "volume_db", to_db, seconds)


## Thoát game: dừng và buông tệp nhạc để không còn playback treo.
func _exit_tree() -> void:
	stop()
	stream = null


## App xuống nền thì dừng, quay lại thì chạy tiếp đúng chỗ, không mở bản thứ hai.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		stream_paused = false
