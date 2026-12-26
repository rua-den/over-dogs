extends SceneTree
const Guide := preload("res://meta/recovery_guide.gd")
var checks := 0
var failures := 0

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	var p := Player.new(Player.default_state())
	p.state.claimed = 8
	p.state.rice = 39
	var id: String = p.state.team[0]
	ck(p.team_for_stage(9).size() > 1, "real guest fixture")
	var ready := Guide.inspect(p,9,true,true,true)
	ck(ready.train.is_empty() and ready.gear.is_empty() and ready.meal and ready.meal_left == 0, "no resources but existing free meal")
	p.state.rice=40
	p.state.bag={"red-collar:1":1}
	var before := p.state.duplicate(true)
	ready=Guide.inspect(p,9,true,true,true)
	ck(ready.train==[id] and ready.gear=={"dog":id,"slot":"collar"}, "one real owned candidate, no borrowed dogs or invented copies")
	ck(p.state==before, "inspect is read-only")
	ck(Guide.inspect(p,9,false,false,false)=={"train":[],"gear":{},"meal":false,"meal_id":"","meal_left":0}, "locked lanes hidden")
	p.state.dogs[id].gear={"collar":{"item":"red-collar","tier":1}}
	ready=Guide.inspect(p,9,true,true,true)
	ck(ready.gear.is_empty(), "only identical worn item, no eligible replacement")
	p.state.bag={"red-collar:2":1}
	ck(not Guide.inspect(p,9,true,true,true).gear.is_empty(), "different tier is real spare")
	p.state.bag={"red-collar:5":5,"unknown:1":1,"red-collar:1":0}
	ck(Guide.inspect(p,9,true,true,true).gear.is_empty(), "invalid tiers, unknown item and zero quantity rejected")
	p.state.dogs[id].level=int(GameData.economy().growth.max_level)
	p.state.rice=999999
	ck(Guide.inspect(p,9,true,true,true).train.is_empty(), "max level")
	p.choose_meal("chao")
	p.meal_fought()
	ready=Guide.inspect(p,9,true,true,true)
	ck(ready.meal and ready.meal_id=="chao" and ready.meal_left==Player.MEAL_FIGHTS-1,"actual remaining free meal buff")
	p.state.meal={"id":"","left":0}
	ready=Guide.inspect(p,9,true,true,true)
	ck(ready.meal_left==0 and ready.meal_id=="" and ready.meal,"exhausted meal remains free choice")
	ck(not Guide.inspect(p,9,true,true,false).meal,"locked meal not offered")
	print("PASS " if failures==0 else "FAIL ", checks-failures,"/",checks," recovery opportunity checks")
	quit(1 if failures>0 else 0)
