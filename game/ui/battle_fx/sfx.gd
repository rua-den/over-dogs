extends Node
## Âm báo. Mỗi tiếng một bộ phát: đang kêu thì không phát chồng.

## Cài đặt chung, 0..1. 0 là tắt.
static var volume: float = 0.8

## Trần âm lượng: thấp hơn nhạc (màn gốc phát nhạc ở -8 dB).
const CEILING_DB := -9.0
const CUES := {
	"bark": preload("res://assets/audio/bark.ogg"),
	"hit": preload("res://assets/audio/hit.ogg"),
	"skill": preload("res://assets/audio/equip.ogg"),
	"windup": preload("res://assets/audio/windup.ogg"),
	"win": preload("res://assets/audio/victory.ogg"),
	"lose": preload("res://assets/audio/defeat.ogg"),
}

## Bù theo số đo (RMS của đoạn 50 ms to nhất), không phải nghe tai: ba tiếng dài nhỉnh hơn hit và equip.
const TRIM_DB := {"windup": -1.0, "win": -1.0, "lose": -3.0}

var _hit_index := 0
var _players: Dictionary = {}
## Tiếng chờ đòn chạm: cue -> mili giây còn lại. Màn trận đếm, nên tạm dừng thì chờ theo.
var _waiting: Dictionary = {}


func _init() -> void:
	for cue: String in CUES:
		var player := AudioStreamPlayer.new()
		player.stream = CUES[cue]
		add_child(player)
		_players[cue] = player


func play(cue: String, delay: float = 0.0) -> void:
	if delay > 0.0:
		if not _waiting.has(cue):
			_waiting[cue] = delay
		return
	var player: AudioStreamPlayer = _players[cue]
	if volume <= 0.0 or not is_inside_tree() or player.playing:
		return
	player.volume_db = CEILING_DB + float(TRIM_DB.get(cue, 0.0)) + linear_to_db(clampf(volume, 0.0, 1.0))
	if cue == "hit":
		_hit_index = (_hit_index + 1) % 4
		player.pitch_scale = [0.91, 1.04, 0.98, 1.10][_hit_index]
	player.play()


func advance(ms: float) -> void:
	for cue: String in _waiting.keys():
		_waiting[cue] -= ms
		if _waiting[cue] <= 0.0:
			_waiting.erase(cue)
			play(cue)
