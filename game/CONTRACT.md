# Hợp đồng giữa các phần • Bước 1

Bản gốc của luật: `prototypes/p0a5-04/campaign/battle.js`. Bước 1 chuyển đúng luật này sang Godot, không đổi số. Luật 12 cún mới thuộc Bước 2.

## Quy ước chung

- Godot 4.8, GDScript có kiểu, renderer Compatibility. Chữ người chơi thấy là tiếng Việt đủ dấu.
- `sim/` không dùng Node, thời gian thật, `randf`, hay tệp lưu. Cùng đầu vào phải cho cùng kết quả.
- `ui/` chỉ đọc trạng thái trận, không sửa.

## `sim/battle_sim.gd` • `class_name BattleSim extends RefCounted`

- `const TICK_MS := 300`, `COLS := 5`, `ROWS := 6`, `STANDARD: Array[int] = [22, 16, 18, 25, 29]`
- `static func create(stage: Dictionary, formation: Array[int], squad: Array[Dictionary]) -> BattleSim`. Trả `null` và `push_error` khi đầu vào sai.
- `static func is_legal_formation(cells: Array[int]) -> bool`
- `func step() -> void` chạy một nhịp 300 ms. Không làm gì khi trận đã xong.
- `func run() -> Dictionary` chạy tới hết, trả đúng cấu trúc `result()`.
- `func result() -> Dictionary` cùng khóa và kiểu với `resultData` của bản web.
- Đọc được: `units: Array[BattleUnit]`, `events: Array[Dictionary]`, `tick: int`, `outcome: String` (`""`, `won`, `lost`, `draw`), `reason: String`, `hold_ms: Array[int]` (cún, quái), `stakes: Array[Dictionary]`, `stage: Dictionary`.
- Sự kiện: `actor`, `target` (`-1` khi không có), `damage`, `splash` (`[[id, sát thương]]`), `type`, `text`, `tick`.
- `BattleUnit` (`sim/battle_unit.gd`): `id, name, breed, art, max_hp, hp, speed, power, range, roster_id, is_foe, cell, gauge, acts, facing, pattern, windup, stake`.

## `sim/stage_catalog.gd` • `class_name StageCatalog extends RefCounted`

- `static func all() -> Array[Dictionary]`, `static func get_stage(id: String) -> Dictionary`, `static func demo_squad() -> Array[Dictionary]`. Đọc từ `data/stages.json`, tệp do `tools/export_web_battle.cjs` sinh ra từ bản web.

## `save/save_store.gd` • `class_name SaveStore extends RefCounted`

- `func _init(directory: String = "user://save")`
- `func load_state() -> Dictionary`, `func save_state(state: Dictionary) -> Error`, `static func default_state() -> Dictionary`
- `last_load_status: String`: `new`, `ok`, `recovered` (dùng bản dự phòng), `unreadable` (cả hai hỏng, giữ nguyên tệp hỏng), `newer` (bản lưu của phiên bản mới hơn, không ghi đè), `blocked` (tệp đang bị khóa; `save_state` trả `ERR_BUSY` cho tới khi `load_state` đọc lại được).
- Trạng thái: `version`, `formation` (5 ô), `speed` (1, 2, 4), `cleared` (mã màn), `battles`.

## Chạy kiểm tra

- `game/tests/run_all.sh` chạy mọi `game/tests/test_*.gd` bằng `--headless --script`. Mỗi tệp `extends SceneTree`, thoát mã 0 khi đạt, khác 0 khi hỏng, và in một dòng bắt đầu bằng `PASS` khi đạt.

## Để lại cho Bước 2

- Sự kiện hiện chỉ có `damage` và `splash`, đủ cho luật web. Khi thêm hồi máu, khiên, đẩy ô: đổi sang danh sách `effects` và dời câu chữ từ `sim/` sang `ui/` để dịch được.
- Máu, sát thương, thanh hành động giữ số nguyên. Hệ số tính theo phần nghìn, dùng một quy tắc làm tròn.
- `BattleSim.RULES_VERSION` phải đổi mỗi khi luật đổi.
