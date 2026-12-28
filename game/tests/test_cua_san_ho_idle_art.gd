extends SceneTree
## Native Main → authored Setup → real battle tokens, with an isolated replay fixture.
const Main := preload("res://ui/main.tscn")
const Preview := preload("res://ui/screens/foe_preview.gd")
const SpriteDb := preload("res://ui/sprite_db.gd")
const Token := preload("res://ui/unit_token.gd")
const Battle := preload("res://ui/battle_screen.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const ART := "cua-san-ho"
const PATH := "res://assets/sprites/cua-san-ho_idle.png"
const SHA := "12f819084808e3645bb7ee755a9979d1ef7682f72d5abdeb9f53467329809dd1"
const NOTE := "Cua San Hô v001 · atlas Idle riêng, 4 hướng × 2 pose; chưa có Run/Bite riêng."
const DIRECTIONS := ["down", "left", "right", "up"]
const MOVES := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
const CELLS := {67:[10,14],68:[10,14],69:[11,13],70:[10],71:[10,14],72:[11,13],73:[10],74:[10,14],75:[11,13]}
const OTHER_CRABS := {"cua-gom":"kiln-crab","cua-dong":"cua-dong","cua-da":"kiln-crab","cua-sat":"kiln-crab"}
const TODAY := "2026-12-28"
var save_dir := "user://test_cua_san_ho_%d" % OS.get_process_id()
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, what: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL Cua San Hô: ", what)
	return ok

func run() -> void:
	var f := GameData.foe(ART)
	ck(f.art == ART and f.art_note == NOTE and f.tag == "shell" and f.hp == 170 and f.power == 19 and f.speed == 90 and f.range == 1 and f.pattern == "near" and f.shell, "only selected actor art and note; original combat contract")
	ck(GameData.stage_count() == 91 and GameData.dogs().size() == 13 and (load("res://data/foes.json") as JSON).data.foes.size() == 42, "original stage/dog/foe counts")
	for id: String in OTHER_CRABS:
		ck(GameData.foe(id).art == OTHER_CRABS[id], "unchanged crab identity " + id)
	ck(not Token.FOE_LOOKS.has(ART), "no new tint, scale or alternate look override")
	ck(FileAccess.get_sha256(PATH) == SHA and PATH in SpriteDb.files(ART), "exact source and native preload path")
	var art := SpriteDb.get_art(ART)
	if not ck(art.has("idle") and not art.has("run") and not art.has("bite"), "only authored idle action"):
		finish()
		return
	var clip: Dictionary = art.idle
	var tex: Texture2D = clip.texture
	ck(tex.resource_path == PATH and tex.get_size() == Vector2(256,512), "dedicated 2×4 native atlas")
	ck(clip.cell == 128 and clip.pivot == Vector2(64,119) and clip.rows == DIRECTIONS and Array(clip.ms).map(func(v: Variant) -> int: return int(v)) == [480,420] and clip.facing_ms.is_empty() and art.down_scale == 1.0, "original 900ms clock with canonical pivot")
	var image := tex.get_image()
	ck(image.has_mipmaps(), "imported native lossless texture has mipmaps")
	var unique: Array[PackedByteArray] = []
	for row: int in 4:
		for col: int in 2:
			var cell := image.get_region(Rect2i(col*128,row*128,128,128))
			ck(cell.get_used_rect().has_area() and cell.get_data() not in unique, "distinct actual authored frame %s.%d" % [DIRECTIONS[row], col])
			var mirror := cell.duplicate() as Image
			mirror.flip_x()
			ck(mirror.get_data() not in unique, "frame is not a copied horizontal mirror")
			unique.append(cell.get_data())
	var preview := Preview.make(ART, 48)
	var thumbnail := preview.get_child(0) as TextureRect
	var crop := thumbnail.texture as AtlasTexture
	ck(preview.custom_minimum_size == Vector2(48,48) and crop.atlas == tex and crop.region == Rect2(15,71,97,48) and crop.filter_clip, "native 48px preview uses exact meaningful-alpha crop")
	preview.free()
	var census: Dictionary = {}
	for stage in (load("res://data/campaign.json") as JSON).data.stages:
		var tiles: Array = []
		for foe in stage.foes:
			if foe.foe == ART:
				tiles.append(int(foe.cell))
		if not tiles.is_empty():
			census[int(stage.id)] = tiles
	ck(census == CELLS, "16 original actor placements in exactly M67–75")
	var fixture := SaveStore.default_state()
	var p := Player.new(fixture.player, func() -> String: return TODAY)
	for stage: int in range(1,75):
		ck(p.claim_stage(stage).ok, "sequential test fixture receipt %d" % stage)
		for epilogue: Dictionary in p.unseen_epilogues():
			p.see("epilogue:" + epilogue.id)
	for dog: String in p.unseen_stories():
		p.see("story:" + dog)
	p.state.sound = false
	p.state.imported = true
	ck(SaveStore.new(save_dir).save_state(fixture) == OK, "isolated test fixture written")
	# Keep existing audio players silent in this visual/route-only headless test.
	var previous_sfx_volume := Sfx.volume
	Sfx.volume = 0.0
	var app := Main.instantiate()
	app.today = func() -> String: return TODAY
	app.save_directory = save_dir
	root.add_child(app)
	for i: int in 5:
		await process_frame
	ck(app.max_open_stage() == 75, "real Main loaded the isolated save")
	for stage: int in CELLS:
		app.open_stage(stage)
		for i: int in 5:
			await process_frame
		if not ck(app.battle != null and app.battle.stage.id == stage, "real Main opened M%d" % stage):
			continue
		var screen: Battle = app.battle
		screen.finish_loading()
		var live_cells: Array = []
		var crab: Token
		for token: Token in screen.board.tokens:
			if not token.unit.is_foe:
				continue
			if token.unit.roster_id == ART:
				crab = token
				live_cells.append(token.unit.cell)
				ck(token.unit.art == ART and token.art.idle.texture == tex, "actual M%d board loads dedicated actor atlas" % stage)
			else:
				ck(token.unit.art == GameData.foe(token.unit.roster_id).art and token.art.idle.texture != tex, "M%d co-spawn keeps original identity %s" % [stage, token.unit.roster_id])
		ck(live_cells == CELLS[stage], "native Setup preserves exact authored tiles M%d" % stage)
		if stage != 69 or crab == null:
			continue
		screen.set_process(false)
		# Directed component check on the actual M69 token, not a claimed
		# naturally observed four-direction gameplay sweep.
		for row: int in 4:
			crab.face(MOVES[row])
			ck(crab.direction == DIRECTIONS[row] and crab.art.idle.texture == tex, "M69 native token faces " + DIRECTIONS[row])
			var phase := fposmod(crab._clock, 900.0)
			crab.advance(fposmod(900.0-phase,900.0),1)
			var start_clock := crab._clock
			for step: Array in [[0.0,0],[479.0,0],[1.0,1],[419.0,1],[1.0,0],[480.0,1],[420.0,0]]:
				crab.advance(float(step[0]),1)
				ck(crab._frame(crab.art.idle) == int(step[1]), "two native animation loops at %s/%s" % [DIRECTIONS[row], crab._clock])
			ck(is_equal_approx(crab._clock-start_clock, 1800.0), "actual animation clock consumed two loops")
		var ref := DogBattle.create(screen.stage, screen.formation, screen.squad, screen.foe_pm)
		if not ck(ref != null, "valid engine reference for M69 replay"):
			continue
		ref.run()
		screen.start_button.pressed.emit()
		screen.skip_intro()
		for i: int in 8400:
			if screen.mode == Battle.Mode.RESULT:
				break
			screen._process(0.125)
		ck(screen.mode == Battle.Mode.RESULT and screen.sim.result() == ref.result() and screen.sim.events == ref.events and screen.board.mismatch() == "", "actual M69 Start→result replays exact engine state/events")
		print("NATIVE M69 replay outcome=", screen.sim.outcome, " tick=", screen.sim.tick, " events=", ref.events.size())
	app.free()
	for i: int in 4:
		await process_frame
	Sfx.volume = previous_sfx_volume
	for f_name: String in DirAccess.get_files_at(save_dir):
		DirAccess.remove_absolute(save_dir.path_join(f_name))
	DirAccess.remove_absolute(save_dir)
	finish()

func finish() -> void:
	print("%s Cua San Hô authored idle art: %d/%d checks" % ["PASS" if failures == 0 else "FAIL", checks-failures, checks])
	quit(0 if failures == 0 else 1)
