class_name DogUnit
extends RefCounted
## Trạng thái một con trong trận. ui/ chỉ đọc.

var id: int = 0
## Mã cún trong đội hoặc mã quái trong màn.
var roster_id: String = ""
var name: String = ""
var art: String = ""
var role: String = ""
var tag: String = ""
var pattern: String = "near"
var is_foe: bool = false
var max_hp: int = 1
var hp: int = 1
var shield: int = 0
## Lực phần nghìn.
var power_m: int = 1000
var speed: int = 100
var range: int = 1
var armor_pm: int = 1000
var cell: int = 0
var gauge: int = 0
var acts: int = 0
var facing: int = 1
var windup: bool = false
## Z-R: the column is locked for an entire actor turn; -1 means no threatened column.
var net_column := -1
var net_caster := false
var cable_caster := false
var cable_armed := false
var gust_caster := false
var gust_index := -1
var gust_next := 0
var mirror_side := 0
var mirror_pending := 0
var magnet_caster := false
var magnet_armed := false
var split_caster := false
var split_armed := false
var split_used := false
var split_phase := 0
var stake: int = -1
## Số lần bị lùi thanh từ lượt gần nhất của nó.
var cuts: int = 0
## Số lượt còn mang dấu và hệ số của dấu.
var mark_turns: int = 0
var mark_pm: int = 1000
## Mã con đang kéo chú ý, -1 khi không có.
var focus: int = -1

var skill: String = ""
var skill_pm: int = 1000
## Cơm trước trận: chiêu đầu nhân thêm.
var first_skill_pm: int = 1000
var set4: String = ""
## Số lượt từ lần tung chiêu trước; đã tung lần nào chưa.
var charge: int = 0
var skill_used: bool = false

# Số của chiêu, đọc sẵn từ skill{} để vòng trận không tra từ điển.
var kind: int = 0
var every: int = 3
var first: int = 3
var hit_pm: int = 0
var cut: int = 0
var shield_pm: int = 0
var self_pm: int = 0
var heal_pm: int = 0
var need_pm: int = 0
var splash_pm: int = 0
var fetch_pm: int = 0
var reach: int = 0
var gauge_gain: int = 0
var turns: int = 0
var targets: int = 0
var kill_gauge: int = 0
var kill_any: bool = false
var draws: bool = false
var below_pm: int = 0
var new_mark_pm: int = 0
var duration_ticks := 0
## Exclusive expiry. Only a real eligible gust or magnet consumes the charge.
var brace_until := -1

var shell: bool = false
## Số mảnh giáp nung còn lại; bằng 0 sau khi vỡ. Vỏ ốc/bọ thường không dùng bộ đếm này.
var summoner := false
var shell_plates: int = 0
## Bị Cắn khắc (rat, toad) / bị Sủa xa khắc (crow, wisp).
var prey_bite: bool = false
var prey_bark: bool = false
var set_canh: bool = false
var set_san: bool = false
var canh_used: bool = false
## Khiên đang có là khiên của bộ Canh Sân.
var canh_shield: bool = false
## Bit theo mã quái đã nhận đòn đầu của con này.
var san_mask: int = 0

var stat_damage: int = 0
var stat_taken: int = 0
var stat_healed: int = 0
var stat_shielded: int = 0
var stat_gauge_given: int = 0
var stat_gauge_cut: int = 0
var stat_set: int = 0
