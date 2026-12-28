extends SceneTree
## Native Board bindings only. No fabricated combat outcomes, no profile writes.
const Board := preload("res://ui/board.gd")
const TOWER := "res://assets/bg/ground-thap-den.webp"
const PREFIX := "res://assets/bg/"
# Frozen 11656ec1 campaign mapping, deliberately independent of new Board path.
const CHAPTER := {1:"ground-ngo-tre",2:"ground-bo-muong",3:"san-lo-gom",4:"ground-kho-thoc",5:"ground-ruong-ngo",6:"ground-gieng-co",7:"ground-dong-nuoc",8:"ground-do-thi",9:"ground-lien-vung",10:"ground-mang-tiep-suc",11:"ground-phong-tuyen-quy-dao",12:"ground-khong-gian-sau"}
const OVERRIDE := {4:"san-phoi",8:"ground-dau-lang",9:"ground-dau-lang",15:"ground-ben-nuoc",68:"ground-lien-vung-ven-bien",69:"ground-lien-vung-ven-bien",71:"ground-tiep-suc-tram-bang",72:"ground-tiep-suc-dai-tin-hieu",74:"ground-quy-dao-vanh-dai"}
const TEAM := ["vang","muc","bap","lap","milo"]
var failures := 0
var checks := 0
var tower_bindings := 0
var campaign_bindings := 0
var weekly_bindings := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)
	return ok

func route(stage: Dictionary, squad: Array[Dictionary], pm: int, expected: String) -> void:
	var formation: Array[int] = []
	for cell: int in [17,16,27,19,18,15,20,21,22,23,24,25,26,28,29]:
		if cell not in stage.get("blocked_cells", []):
			formation.append(cell)
		if formation.size() == squad.size():
			break
	var original := stage.duplicate(true)
	var sim := DogBattle.create(stage,formation,squad,pm)
	if not ck(sim != null, "canonical native encounter " + str(stage.id)):
		return
	var board := Board.new()
	root.add_child(board)
	board.size = Vector2(root.size.x-16, maxf(240,root.size.y-160))
	for fighting: bool in [false,true]:
		board.show_sim(sim,fighting)
		ck(board.background != null and board.background.resource_path == expected, "actual Board %s %s at %s" % [stage.id,"fight" if fighting else "setup",root.size])
		ck(board.sim == sim and board.fighting == fighting and board.tokens.size() == sim.units.size(), "same engine and actual native tokens")
		ck(sim.stage == original and stage == original and sim.tick == 0 and sim.events.is_empty(), "view does not mutate encounter/clock/events")
		if stage.get("mode") == "tower":
			tower_bindings += 1
		elif stage.get("mode") == "weekly":
			weekly_bindings += 1
		else:
			campaign_bindings += 1
	board.free()

func run() -> void:
	ck(GameData.stage_count()==86 and GameData.stage(78).chapter==12,"frozen M1–78 subset retained in current 86-stage catalog")
	var texture := load(TOWER) as Texture2D
	ck(texture != null and texture.get_size()==Vector2(640,640),"actual imported 640 square Tower plate")
	var campaign_before := GameData.data().duplicate(true)
	var p := Player.new(Player.default_state())
	var state_before := p.state.duplicate(true)
	var units: Array[Dictionary] = []
	for id: String in TEAM:
		units.append(Progression.build_unit(id,{"level":20,"star":2,"gear":{}},{},TEAM))
	for px: Vector2i in [Vector2i(320,568),Vector2i(412,915)]:
		root.size=px
		await process_frame
		for n: int in range(1,79):
			var chapter: int = int(GameData.stage(n).chapter)
			var expected := PREFIX+String(OVERRIDE.get(n,CHAPTER.get(chapter,"ground-ngo-tre")))+".webp"
			ck(Board.background_for(n).resource_path==expected,"frozen numeric background_for M%d"%n)
			route(Progression.stage_for_battle(n),p.squad_for_stage(n),Progression.foe_pm(n),expected)
		for floor_n: int in range(1,31):
			var s := Challenges.tower_stage(20,29,floor_n)
			route(s,units,int(s.foe_pm),TOWER)
		for week: int in range(3):
			var s := Challenges.weekly_stage(30,week)
			route(s,Challenges.weekly_squad(TEAM),int(s.foe_pm),PREFIX+"ground-ngo-tre.webp")
		# Flush queued overlay nodes between viewport-sized passes.
		await process_frame
	ck(tower_bindings==120 and campaign_bindings==312 and weekly_bindings==12,"all 30/78/3 x setup/fight x 2 actual Board sizes")
	ck(GameData.data()==campaign_before and p.state==state_before,"shared catalog/player untouched")
	print("%s Tower ground binding: %d checks, %d tower/%d campaign/%d weekly Board bindings, %d failures" % ["PASS" if failures==0 else "FAIL",checks,tower_bindings,campaign_bindings,weekly_bindings,failures])
	quit(0 if failures==0 else 1)
