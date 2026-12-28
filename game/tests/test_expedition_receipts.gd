extends SceneTree
## Isolated actual Godot simulation + SaveStore transactions. The old earned
## M90 fixture is source; synthetic boundary ledgers are labelled below.
const FIXTURE := "res://tests/fixtures/c16-pilot/0/save.json"
const TODAY := "2026-12-28"
const STORE := preload("res://save/save_store.gd")
const ROUTE := preload("res://meta/expedition.gd")
var root_dir := "user://test_expedition_receipts_%d" % OS.get_process_id()
var case_n := 0
var checks := 0
var failed := 0
var formation: Array[int] = [22,16,18,25,29]


func _initialize() -> void:
	run.call_deferred()


func ck(ok: bool, why: String) -> bool:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL Expedition: ", why)
	return ok


func make_dir() -> String:
	case_n += 1
	var path := root_dir.path_join("case_%d" % case_n)
	DirAccess.make_dir_recursive_absolute(path)
	return path


func write(path: String, value: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		ck(false, "write test fixture " + path)
		return
	file.store_string(value)
	file.close()


func bytes(dir: String) -> Dictionary:
	var out := {}
	for path: String in DirAccess.get_files_at(dir):
		out[path] = FileAccess.get_file_as_bytes(dir.path_join(path))
	return out


func clear_dir(dir: String) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		clear_dir(dir.path_join(sub))
	for file: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)


func fixture(dir: String) -> SaveStore:
	write(dir.path_join(STORE.MAIN), FileAccess.get_file_as_string(FIXTURE))
	return STORE.new(dir)


func player(state: Dictionary) -> Player:
	return Player.new(state.player, func() -> String: return TODAY)


func natural(stage: Dictionary, squad: Array[Dictionary], pm: int = -1) -> DogBattle:
	var order: Array[int] = formation.slice(0,squad.size())
	var b := DogBattle.create(stage, order, squad, int(stage.foe_pm) if pm < 0 else pm)
	if b != null: b.run()
	return b


func receipt_state(before: Dictionary, after: Dictionary, wave: int, grant: Dictionary) -> bool:
	var expected := before.duplicate(true)
	expected.player.rice = mini(Player.CAP, int(before.player.rice) + int(grant.rice))
	expected.player.stone = mini(Player.CAP, int(before.player.stone) + int(grant.stone))
	expected.player.expedition = {"seed":ROUTE.SEED, "rules_version":ROUTE.RULE_VERSION, "cleared":wave}
	# Compare only in-memory fields before SaveStore computes a new schema.
	return after == expected


func run() -> void:
	var source_dir := make_dir()
	var source := fixture(source_dir)
	var old := source.load_state()
	if not ck(source.last_load_status == "ok" and old.version == STORE.SPACE_VERSION and old.player.claimed == 90 and old.player.seen.has(Player.EXPEDITION_EPILOGUE), "real earned M90/v5 test fixture"):
		finish()
		return
	formation.assign(old.formation)
	ck(not old.player.has("expedition"), "v5 has no optional ledger")
	var fresh := player(old)
	var old_before := old.duplicate(true)
	ck(fresh.expedition_available() and fresh.expedition_progress() == {"seed":ROUTE.SEED, "rules_version":1, "cleared":0}, "M90 acknowledgement alone opens mode; M91 not required")
	var copy := fresh.expedition_progress()
	copy.cleared = 99
	ck(old == old_before and fresh.expedition_progress().cleared == 0, "preview ledger read-only, never creates version6")
	var stage := fresh.expedition_stage()
	ck(stage == ROUTE.stage(ROUTE.SEED,1) and str(stage.id) == "expedition:1:20261228:1" and stage.goal == "eliminate", "exact mode seed and next wave")
	ck(fresh.expedition_squad() == fresh.tower_squad() and fresh.expedition_squad().size() == 5, "real five owned builds")
	var saved_team := fresh.expedition_squad()
	old.player.meal = {"id":"chao","left":5}
	ck(fresh.expedition_squad() == saved_team and old.player.meal.left == 5, "mode neither applies nor consumes meals")
	old.player.meal = old_before.player.meal.duplicate(true)
	ck(old == old_before, "pure mode preview preserves complete old state")
	# Opening/inspecting alone remains exactly v5, including byte-equivalent body.
	var old_body: String = JSON.parse_string(FileAccess.get_file_as_string(source_dir.path_join(STORE.MAIN))).body
	ck(source.save_state(old) == OK, "old v5 save writes without expedition")
	var pre_mode_file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source_dir.path_join(STORE.MAIN)))
	ck(pre_mode_file.version == STORE.SPACE_VERSION and pre_mode_file.body == old_body, "existing canonical v5 body byte-identical before expedition success")
	gate_cases(old_before)
	var b := natural(stage, saved_team)
	if not ck(b != null and b.outcome == "won", "genuine current M90 fixture wins first generated wave"):
		if b != null: print("NATIVE wave1 fixture outcome=", b.outcome, " ticks=",b.tick)
		finish()
		return
	ck(b.expedition_receipt_matches(stage,saved_team), "valid actual terminal simulation proof")
	print("NATIVE Expedition first clear actual fixture outcome=",b.outcome," ticks=",b.tick," events=",b.events.size())
	forgery_cases(old_before, b)
	loss_case(old_before)
	var got := fresh.claim_expedition(b)
	var reward := ROUTE.reward(1)
	ck(got.ok and got.first_clear and got.wave == 1 and got.cleared == 1 and got.reward == reward and got.rice == reward.rice and got.stone == reward.stone, "one actual reward plus high-watermark")
	ck(receipt_state(old_before, old, 1, reward), "atomic in-memory diff only wallet and mode ledger")
	var now := old.duplicate(true)
	ck(not fresh.claim_expedition(b).ok and old == now, "same terminal stale attempt never pays again")
	ck(source.save_state(old) == OK, "one durable combined wallet+ledger write")
	var file_after: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source_dir.path_join(STORE.MAIN)))
	ck(file_after.version == STORE.VERSION and STORE.VERSION == 6, "first actual successful wave writes schema v6")
	var restored := STORE.new(source_dir).load_state()
	now.version = 6
	ck(restored == now, "cold v6 reload preserves exact full player including new receipt")
	var cold := player(restored)
	ck(cold.expedition_stage() == ROUTE.stage(ROUTE.SEED,2) and not cold.claim_expedition(b).ok and restored == now, "next wave after cold reload; old battle cannot mint")
	# A current-client caller cannot downgrade a *committed* ledger even by
	# deleting the field and manually changing its version to 5.
	var guard_store := STORE.new(source_dir)
	guard_store.load_state()
	var old_attempt := old_before.duplicate(true)
	var before_files := bytes(source_dir)
	ck(guard_store.save_state(old_attempt) == ERR_INVALID_DATA and bytes(source_dir) == before_files, "current-client v6 -> v5 downgrade blocked")
	var next_b := natural(cold.expedition_stage(), cold.expedition_squad())
	if ck(next_b != null and next_b.outcome == "won", "real owned fixture naturally wins next resumed wave"):
		var prior := restored.duplicate(true)
		var second := cold.claim_expedition(next_b)
		ck(second.ok and second.reward == ROUTE.reward(2) and receipt_state(prior, restored, 2, ROUTE.reward(2)), "second current wave advances wallet+watermark exactly once")
		ck(guard_store.save_state(restored) == OK, "monotonic next wave saves after attempted downgrade rejection")
		var after_two := STORE.new(source_dir).load_state()
		var cold_two := player(after_two)
		ck(cold_two.expedition_progress().cleared == 2 and cold_two.expedition_stage() == ROUTE.stage(ROUTE.SEED,3) and not cold_two.claim_expedition(next_b).ok, "second cold resume and replay watermark")
	cap_cases(old_before, b)
	corrupt_cases(old_before)
	stop_cases(old_before, b)
	concurrent_case(b)
	finish()


func gate_cases(old: Dictionary) -> void:
	var no := old.duplicate(true)
	no.player.claimed = 89
	ck(not player(no).expedition_available() and player(no).expedition_stage().is_empty(), "M89 with flag still locked")
	no = old.duplicate(true)
	no.player.seen.erase(Player.EXPEDITION_EPILOGUE)
	ck(not player(no).expedition_available(), "M90 unread story locked")
	no.player.seen = Player.EXPEDITION_EPILOGUE
	ck(not player(no).expedition_available(), "malformed seen string cannot unlock")
	no = old.duplicate(true)
	no.player.claimed = 91
	ck(player(no).expedition_available() and player(no).expedition_stage() == player(old).expedition_stage(), "M91 independent of same expedition seed/wave")
	no.player.team = ["guest"]
	ck(player(no).expedition_squad().is_empty(), "invalid/unowned team never deploys")
	var clean := STORE.default_state()
	clean.player.claimed = 60
	ck(not player(clean).expedition_available() and STORE.version_for_progress(60) == 4 and not clean.player.has("expedition"), "pre-expedition core unchanged")
	ck(STORE.version_for_progress(61) == 5 and STORE.version_for_progress(90) == 5 and STORE.version_for_progress(90,true) == 6, "explicit v4/v5/v6 version gates")


func forgery_cases(old: Dictionary, genuine: DogBattle) -> void:
	var state := old.duplicate(true)
	var p := player(state)
	var stage := p.expedition_stage()
	var squad := p.expedition_squad()
	var before := state.duplicate(true)
	var order: Array[int] = formation.duplicate()
	ck(DogBattle.setup_view(stage,order,squad,int(stage.foe_pm)) == null, "setup_view explicitly cannot authorize expedition")
	var forced := DogBattle.create(stage,order,squad,int(stage.foe_pm))
	ck(forced != null and not p.claim_expedition(forced).ok and state == before, "unstarted setup cannot pay")
	if forced != null:
		forced.tick = 1
		forced.outcome = "won"
		forced.reason = "elimination"
		ck(not p.claim_expedition(forced).ok and state == before, "forced public outcome cannot pay")
		# Calling private finish alone also cannot invent a zero-live-foe result.
		forced._finish("won","elimination")
		ck(not p.claim_expedition(forced).ok and state == before, "forced finish with live foes cannot pay")
	var changed := stage.duplicate(true)
	changed["noncanonical_test_marker"] = true
	var mutated := natural(changed,squad)
	if ck(mutated != null and mutated.outcome == "won", "noncanonical launch isolated test produced real terminal"):
		mutated.stage = stage.duplicate(true)
		ck(not p.claim_expedition(mutated).ok and state == before, "canonical-looking stage after wrong launch rejected")
	var wrong_pm := natural(stage,squad,int(stage.foe_pm) + 1)
	ck(wrong_pm != null and not p.claim_expedition(wrong_pm).ok and state == before, "wrong multiplier cannot pay")
	var wrong_squad: Array[Dictionary] = squad.duplicate(true)
	wrong_squad[0].hp += 1
	var fake := natural(stage,wrong_squad)
	ck(fake != null and not p.claim_expedition(fake).ok and state == before, "noncanonical personal build cannot pay")
	var old_stage := genuine.stage.duplicate(true)
	genuine.stage.wave += 1
	ck(not p.claim_expedition(genuine).ok and state == before, "genuine terminal mutated after launch rejected")
	genuine.stage = old_stage
	ck(genuine.expedition_receipt_matches(stage,squad), "restored genuine test witness is still exact")


func loss_case(old: Dictionary) -> void:
	# Labelled synthetic low-level owned-build test state; the loss is an actual
	# DogBattle execution, never a forged result flag or alleged campaign play.
	var state := old.duplicate(true)
	# A first wave can intentionally be gentle. Stress a later generated wave
	# with one actual owned lv1 build, not a spoofed loss/outcome.
	state.player.dogs = {"vang":{"level":1,"star":1,"gear":{}}}
	state.player.team = ["vang"]
	state.player.expedition = {"seed":ROUTE.SEED,"rules_version":1,"cleared":25}
	var p := player(state)
	ck(p.expedition_squad().size() == 1, "valid single owned deployment without a guest")
	var stage := p.expedition_stage()
	var before := state.duplicate(true)
	var loss := natural(stage,p.expedition_squad())
	ck(loss != null and loss.outcome == "lost", "actual generated-wave loss on weak synthetic squad")
	ck(not p.claim_expedition(loss).ok and state == before and p.expedition_stage() == stage, "loss pays zero and exact same wave/seed remains")
	print("NATIVE Expedition weak fixture outcome=",loss.outcome if loss != null else "invalid")


func cap_cases(old: Dictionary, b: DogBattle) -> void:
	var state := old.duplicate(true)
	state.player.rice = Player.CAP - 1
	state.player.stone = Player.CAP
	var p := player(state)
	var receipt := p.claim_expedition(b)
	ck(receipt.ok and receipt.reward == {"rice":1,"stone":0} and state.player.rice == Player.CAP and state.player.stone == Player.CAP, "receipt shows actual saturated wallet grant")
	# Synthetic valid high-watermark at the hard cap (no claim of playing 1M).
	state = old.duplicate(true)
	state.player.expedition = {"seed":ROUTE.SEED, "rules_version":1, "cleared":ROUTE.MAX_WAVE}
	p = player(state)
	var before := state.duplicate(true)
	ck(p.expedition_available() and p.expedition_stage().is_empty() and not p.claim_expedition(b).ok and state == before, "hard cap never wraps, repeats or grants")


func envelope(state: Dictionary, version: int, revision: int) -> String:
	var body := JSON.stringify(state)
	return JSON.stringify({"version":version,"revision":revision,"body":body,"checksum":("%d\n%d\n%s" % [version,revision,body]).sha256_text()})


func corrupt_cases(old: Dictionary) -> void:
	var good := old.duplicate(true)
	good.version = 6
	good.player.expedition = {"seed":ROUTE.SEED,"rules_version":1,"cleared":1}
	var cases: Array[Dictionary] = []
	for wrong: Dictionary in [{}, {"seed":1,"rules_version":1,"cleared":1},{"seed":ROUTE.SEED,"rules_version":2,"cleared":1},{"seed":ROUTE.SEED,"rules_version":1,"cleared":1.5},{"seed":ROUTE.SEED,"rules_version":1,"cleared":0},{"seed":ROUTE.SEED,"rules_version":1,"cleared":ROUTE.MAX_WAVE+1},{"seed":ROUTE.SEED,"rules_version":1,"cleared":1,"extra":true}]:
		var bad := good.duplicate(true)
		bad.player.expedition = wrong
		cases.append(bad)
	var missing := good.duplicate(true)
	missing.player.erase("expedition")
	cases.append(missing)
	var locked := good.duplicate(true)
	locked.player.seen.erase(Player.EXPEDITION_EPILOGUE)
	cases.append(locked)
	var wrong_body := good.duplicate(true)
	wrong_body.version = 5
	cases.append(wrong_body)
	for index: int in cases.size():
		var dir := make_dir()
		write(dir.path_join(STORE.BACKUP), envelope(old,5,7))
		write(dir.path_join(STORE.MAIN), envelope(cases[index],6,8))
		var before := bytes(dir)
		var store := STORE.new(dir)
		var blocked := store.load_state()
		ck(store.last_load_status == "newer" and blocked == STORE.default_state(), "checksum-valid malformed v6 ledger blocks instead of silently reopening backup %d" % index)
		ck(store.save_state(blocked) == ERR_UNAVAILABLE and bytes(dir) == before, "blocked v6 cannot overwrite any save bytes %d" % index)
	var unsafe := good.duplicate(true)
	unsafe.player.expedition.cleared = -1
	var clean_dir := make_dir()
	ck(STORE.new(clean_dir).save_state(unsafe) == ERR_INVALID_DATA and bytes(clean_dir).is_empty(), "malformed live ledger refused before storage mutation")
	var unknown_live := good.duplicate(true)
	unknown_live.version = 7
	ck(STORE.new(clean_dir).save_state(unknown_live) == ERR_UNAVAILABLE and bytes(clean_dir).is_empty(), "future caller-provided v7 cannot be downgraded even with valid-looking ledger")
	# Labelled synthetic valid stored watermark to check monotonic v6 authority.
	var high := good.duplicate(true)
	high.player.expedition.cleared = 10
	var monotonic_dir := make_dir()
	var monotonic_store := STORE.new(monotonic_dir)
	ck(monotonic_store.save_state(high) == OK, "synthetic valid v6 high-water fixture stored")
	monotonic_store = STORE.new(monotonic_dir)
	monotonic_store.load_state()
	var high_files := bytes(monotonic_dir)
	high.player.expedition.cleared = 9
	ck(monotonic_store.save_state(high) == ERR_INVALID_DATA and bytes(monotonic_dir) == high_files, "valid-looking lower watermark cannot replace committed one")
	var old_dir := make_dir()
	var injected := good.duplicate(true)
	injected.version = 5
	write(old_dir.path_join(STORE.MAIN), envelope(injected,5,9))
	var prior := STORE.new(old_dir).load_state()
	ck(prior.version == 5 and not prior.player.has("expedition") and player(prior).expedition_progress().cleared == 0, "v5 unknown key cannot mint paid ledger")
	var future := old.duplicate(true)
	future.player.claimed = GameData.stage_count() + 1
	write(old_dir.path_join(STORE.MAIN), envelope(future,5,10))
	var old_store := STORE.new(old_dir)
	old_store.load_state()
	ck(old_store.last_load_status == "newer", "future campaign v5 still read-only, not clamped to60")
	# Ordinary corrupted bytes still recover a whole older coherent state, not
	# a reward-only state. A valid-checksum malformed ledger above is different.
	var recover_dir := make_dir()
	write(recover_dir.path_join(STORE.BACKUP), envelope(old,5,7))
	var corrupt_text := envelope(good,6,8)
	var corrupt_json: Dictionary = JSON.parse_string(corrupt_text)
	corrupt_json.checksum = "bad"
	write(recover_dir.path_join(STORE.MAIN), JSON.stringify(corrupt_json))
	var recovery := STORE.new(recover_dir)
	var recovered := recovery.load_state()
	ck(recovery.last_load_status == "recovered" and not recovered.player.has("expedition") and recovered.player.rice == old.player.rice and recovered.player.stone == old.player.stone, "checksum-corrupt v6 recovers whole coherent v5 backup")


func export_stop_case(point: String, dir: String) -> void:
	var destination := OS.get_environment("OD_EXPEDITION_V6_STOP_EXPORT")
	if destination.is_empty():
		return
	if not destination.is_absolute_path() or not DirAccess.dir_exists_absolute(destination):
		ck(false, "old-reader export requires existing isolated absolute directory")
		return
	var child := destination.path_join(point)
	if DirAccess.make_dir_absolute(child) != OK:
		ck(false, "refuse overwrite old-reader fixture " + point)
		return
	for name: String in [STORE.MAIN,STORE.BACKUP,STORE.TEMP]:
		var path := dir.path_join(name)
		if FileAccess.file_exists(path):
			ck(DirAccess.copy_absolute(path,child.path_join(name)) == OK, "retain stopped fixture for actual old reader " + point + "/" + name)


func stop_cases(old: Dictionary, b: DogBattle) -> void:
	for point: String in STORE.STOP_POINTS:
		var dir := make_dir()
		var store := fixture(dir)
		var state := store.load_state()
		ck(store.save_state(state) == OK, "establish good v5 main+backup before " + point)
		var p := player(state)
		ck(p.claim_expedition(b).ok, "real in-memory first receipt before " + point)
		store.stop_after = point
		ck(store.save_state(state) == ERR_SKIP, "injected stop " + point)
		export_stop_case(point,dir)
		var cold_store := STORE.new(dir)
		var cold := cold_store.load_state()
		var next := player(cold)
		var advanced := point in ["main_rotated","tmp_promoted"]
		var grant := ROUTE.reward(1)
		ck(next.expedition_progress().cleared == (1 if advanced else 0) and cold.version == (6 if advanced else 5), "coherent recovered version/watermark " + point)
		ck(cold.player.rice == int(old.player.rice) + (int(grant.rice) if advanced else 0) and cold.player.stone == int(old.player.stone) + (int(grant.stone) if advanced else 0), "coherent recovered wallet " + point)
		if advanced:
			var before := cold.duplicate(true)
			ck(not next.claim_expedition(b).ok and cold == before, "durable first receipt never duplicates after " + point)
		else:
			ck(next.claim_expedition(b).ok and cold_store.save_state(cold) == OK, "undurable settlement recoverable exactly once " + point)
			var reload := STORE.new(dir).load_state()
			ck(player(reload).expedition_progress().cleared == 1 and reload.player.rice == int(old.player.rice) + int(grant.rice), "cold reread after retry " + point)


func concurrent_case(b: DogBattle) -> void:
	var dir := make_dir()
	var a := fixture(dir)
	var x := a.load_state()
	var other := STORE.new(dir)
	var y := other.load_state()
	ck(player(x).claim_expedition(b).ok and player(y).claim_expedition(b).ok, "two stale windows can hold same in-memory new receipt")
	ck(a.save_state(x) == OK and other.save_state(y) == ERR_ALREADY_IN_USE, "SaveStore rejects stale concurrent write, first payment only")
	var final := STORE.new(dir).load_state()
	ck(final.version == 6 and player(final).expedition_progress().cleared == 1 and final.player.rice == x.player.rice and final.player.stone == x.player.stone, "durable winning window preserved exact wallet and watermark")


func finish() -> void:
	clear_dir(root_dir)
	print("%s Expedition receipt/store: %d/%d checks" % ["PASS" if failed == 0 else "FAIL",checks-failed,checks])
	quit(0 if failed == 0 else 1)
