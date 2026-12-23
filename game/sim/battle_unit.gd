class_name BattleUnit
extends RefCounted
## Một cá thể trong trận. Chỉ BattleSim được sửa.

var id: int = 0
var name: String = ""
var breed: String = ""
var art: String = ""
var max_hp: int = 0
var hp: int = 0
var speed: int = 0
var power: int = 0
@warning_ignore("shadowed_global_identifier")
var range: int = 1
## Mã cún trong đàn (String hoặc int); null với quái.
var roster_id: Variant = null
var is_foe: bool = false
var cell: int = 0
var gauge: int = 0
var acts: int = 0
var facing: int = 1
var pattern: String = "near"
var windup: bool = false
## Ô cọc được giao ở màn giữ sân; -1 khi không có.
var stake: int = -1
