extends SceneTree
## Cả hai loại cóc cùng lên một bàn nhưng PHẢI nạp đúng texture riêng.
## Test nguồn + native BattleScreen, không mô tả đây là ảnh chụp thiết bị.

const SpriteDb := preload("res://ui/sprite_db.gd")
const BattleScreen := preload("res://ui/battle_screen.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")

var failures := 0

func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + description)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var boss_clip: Dictionary = SpriteDb.get_art("coc-tia").get("idle", {})
	var normal_clip: Dictionary = SpriteDb.get_art("bog-toad").get("idle", {})
	_check(not boss_clip.is_empty() and not normal_clip.is_empty(), "both imported native clips exist")
	if failures:
		quit(1)
		return
	_check(boss_clip.texture.resource_path == "res://assets/sprites/coc-tia_idle.png", "dedicated boss texture")
	_check(boss_clip.texture != normal_clip.texture, "not a tinted normal frog")
	_check(boss_clip.cell == 128 and boss_clip.pivot == Vector2(64,119), "foot pivot and cell unchanged")
	_check(Array(boss_clip.rows).size() == 4 and ",".join(PackedStringArray(boss_clip.rows)) == "down,left,right,up" and boss_clip.ms.size() == 2 and int(boss_clip.ms[0]) == 480 and int(boss_clip.ms[1]) == 420, "row order and timing")
	var atlas := Image.load_from_file(ProjectSettings.globalize_path(boss_clip.texture.resource_path))
	if atlas == null or atlas.is_empty():
		_check(false, "read source PNG on development checkout")
		quit(1)
		return
	_check(atlas.get_size() == Vector2i(256,512) and atlas.detect_alpha() != Image.ALPHA_NONE, "2x4 RGBA atlas")
	var hashes: Dictionary = {}
	for row in range(4):
		for frame in range(2):
			var cell := atlas.get_region(Rect2i(frame*128,row*128,128,128))
			var visible := cell.get_used_rect()
			_check(visible.size.x > 55 and visible.size.y > 35 and visible.end.y == 120, "opaque pose correctly anchored: %s/%s" % [row,frame])
			_check(visible.position.x > 0 and visible.end.x < 128 and visible.position.y > 0, "silhouette inside runtime tile")
			var hashctx := HashingContext.new()
			hashctx.start(HashingContext.HASH_SHA256)
			hashctx.update(cell.get_data())
			hashes[hashctx.finish().hex_encode()] = true
	_check(hashes.size() == 8, "eight distinct decoded RGBA poses")
	# Art fixture: do not start audio playback in a dummy-driver render test.
	var prior_volume: float = Sfx.volume
	Sfx.volume = 0.0
	var host := Control.new()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var team: Array = GameData.DOG_IDS.slice(0,5)
	var squad: Array[Dictionary] = []
	for dog_id: String in team:
		squad.append(Progression.build_unit(dog_id, {"level":1,"star":1,"gear":{}},
				{"collar":1,"vest":1,"band":1,"paws":1}, team))
	for stage in [19,20]:
		var screen := BattleScreen.new()
		host.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var formation: Array[int] = []
		screen.build(Progression.stage_for_battle(stage), formation, squad, Progression.foe_pm(stage), 1, host)
		await process_frame
		await process_frame
		screen.finish_loading()
		screen.start()
		screen.skip_intro()
		screen.board.advance(1000, 1)
		var boss_count := 0
		var normal_count := 0
		for token in screen.board.tokens:
			if token.unit.roster_id == "coc-tia":
				boss_count += 1
				_check(token.art.idle.texture == boss_clip.texture and token.material == null, "authored boss pixels in native battle without recolor")
			elif token.unit.roster_id == "coc":
				normal_count += 1
				_check(token.art.idle.texture == normal_clip.texture, "normal toad remains separate")
		_check(boss_count == 1, "one dedicated boss in stage %s" % stage)
		if stage == 20:
			_check(normal_count == 2, "two regular toads on stage 20 share neither boss texture nor legacy shader")
		print("stage %s: boss=%s ordinary=%s" % [stage,boss_count,normal_count])
		host.remove_child(screen)
		screen.free()
	host.free()
	await process_frame
	await process_frame
	Sfx.volume = prior_volume
	if not failures:
		print("PASS: native stages 19/20 bind real distinct Cóc Tía atlas; 8 distinct grounded poses, normal Cóc bùn unchanged")
	quit(1 if failures else 0)
