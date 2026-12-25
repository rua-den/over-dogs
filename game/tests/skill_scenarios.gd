extends RefCounted
## Dựng đúng một lượt tung chiêu trên màn trận thật, cho kiểm tra và ảnh chụp.

const BattleScreen := preload("res://ui/battle_screen.gd")

## chiêu -> {dogs: [[ô, mã, phần trăm máu]], foes: [[ô, mã, phần trăm máu, thanh]], fx: [...]}
const ALL := {
	"guard": {"dogs": [[27, "vang", 100], [17, "muc", 30]], "foes": [[12, "chuot", 100, 0], [13, "chuot", 100, 0]],
		"fx": ["dash_trail", "bubble", "alert", "num_shield"]},
	"herd": {"dogs": [[16, "muc", 100]], "foes": [[11, "chuot", 100, 700]], "fx": ["circle", "push_arrow", "gauge_down", "num_damage"]},
	"aura": {"dogs": [[22, "tuyet", 70], [17, "vang", 40], [21, "muc", 40]], "foes": [[12, "chuot", 100, 0]],
		"fx": ["glow", "heart", "num_heal"]},
	"nip": {"dogs": [[17, "milo", 100]], "foes": [[12, "chuot", 100, 700]], "fx": ["bite", "gauge_down", "alert", "num_damage"]},
	"dig": {"dogs": [[27, "lap", 100]], "foes": [[12, "chuot", 100, 0], [2, "qua", 100, 0]], "fx": ["mound", "impact", "num_damage"]},
	"leap": {"dogs": [[22, "xoay", 100]], "foes": [[7, "chuot", 20, 0], [1, "chuot", 100, 0]], "fx": ["arc", "impact", "gauge_up"]},
	"bark": {"dogs": [[22, "bap", 100], [26, "muc", 40]], "foes": [[12, "chuot", 10, 0], [11, "chuot", 100, 0]],
		"fx": ["bark_ring", "fetch", "num_heal"]},
	"mark": {"dogs": [[22, "dau", 100]], "foes": [[12, "coc", 100, 0]], "fx": ["sniff", "paw"]},
	"trick": {"dogs": [[22, "xu", 100]], "foes": [[12, "chuot", 100, 800], [11, "chuot", 100, 800]],
		"fx": ["twirl", "question", "gauge_down"]},
	"howl": {"dogs": [[17, "may", 100], [16, "vang", 100], [18, "milo", 100], [22, "bap", 100]], "foes": [[12, "chuot", 100, 0]],
		"fx": ["howl_ring", "moon", "gauge_up", "note"]},
	"nap": {"dogs": [[22, "bao", 60], [21, "vang", 30], [23, "muc", 30]], "foes": [[2, "qua", 100, 0]],
		"fx": ["zzz", "snore", "heart", "num_heal"]},
	"zoom": {"dogs": [[20, "bong", 100], [21, "vang", 100], [15, "milo", 100]], "foes": [[12, "chuot", 100, 0]],
		"fx": ["zoom_trail", "bubble", "num_shield"]},
}


## Màn trận mới, con đầu tiên đầy thanh và đủ lượt tung chiêu; chưa chạy nhịp nào.
static func make(skill: String, host: Control) -> BattleScreen:
	var spec: Dictionary = ALL[skill]
	var team: Array = spec.dogs.map(func(d: Array) -> String: return d[1])
	var squad: Array[Dictionary] = []
	var formation: Array[int] = []
	var slots := {"collar": 1, "vest": 1, "band": 1, "paws": 1}
	for d: Array in spec.dogs:
		formation.append(d[0])
		squad.append(Progression.build_unit(d[1], {"level": 1, "star": 1, "gear": {}}, slots, team))
	var foes: Array[Dictionary] = []
	for f: Array in spec.foes:
		var entry := GameData.foe(f[1]).duplicate()
		entry["cell"] = f[0]
		foes.append(entry)
	var battle := BattleScreen.new()
	host.add_child(battle)
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	battle.build({"id": 0, "name": "Thử chiêu", "goal": "eliminate", "foes": foes}, formation, squad, 1000, 1, host)
	battle.set_process(false)
	battle.start()
	var units := battle.sim.units
	for i: int in units.size():
		var percent: int = spec.dogs[i][2] if i < spec.dogs.size() else spec.foes[i - spec.dogs.size()][2]
		@warning_ignore("integer_division")
		units[i].hp = maxi(1, units[i].max_hp * percent / 100)
		units[i].gauge = 0 if i < spec.dogs.size() else int(spec.foes[i - spec.dogs.size()][3])
	units[0].gauge = 1000 - units[0].speed
	units[0].charge = 9
	battle.board.show_sim(battle.sim, true)
	battle.finish_loading()
	return battle


static func cast(battle: BattleScreen) -> void:
	battle.step_sim()
	battle._drain()
