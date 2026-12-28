extends SceneTree
## Receipt/decoder regression, not a simulated or human campaign win.
## The native route/ending screen is independently covered by test_zs_map_save
## and docs/qa/post60/earned/probe.gd.

const TODAY := "2026-12-25"
const OLD_FLAG := "epilogue:vet-sang-sau-gieng-co"
const SPACE_ID := "trai-dat-an-toan"
const SPACE_FLAG := "epilogue:" + SPACE_ID
const COMPAT_MARKER := "overdogs-space-decoder-fixture-v1"
var case_root := "user://test_space_receipts_%s" % Time.get_ticks_usec()
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + label)


func _bytes(directory: String, file: String = SaveStore.MAIN) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(directory.path_join(file))


func _export_case(name: String) -> void:
	var output := OS.get_environment("OD_ZS_COMPAT_EXPORT")
	if output == "":
		return
	if not output.is_absolute_path() or not DirAccess.dir_exists_absolute(output):
		_check(false, "compatibility export requires an existing absolute directory")
		return
	var directory := output.path_join(name)
	if DirAccess.make_dir_absolute(directory) != OK:
		_check(false, "refuse existing or unavailable compatibility directory " + name)
		return
	for file: String in [SaveStore.MAIN, SaveStore.BACKUP]:
		_check(DirAccess.copy_absolute(case_root.path_join(file), directory.path_join(file)) == OK,
			"export isolated generated " + name + "/" + file)
	var marker := FileAccess.open(directory.path_join("fixture.marker"), FileAccess.WRITE)
	_check(marker != null and marker.store_string(COMPAT_MARKER), "mark generated compatibility fixture")


func _run() -> void:
	_check(GameData.stage_count() == 91 and GameData.stage(79).chapter == 13 and GameData.stage(82).chapter==13 and GameData.stage(83).chapter==14 and GameData.stage(91).has("gate_routes"), "finite C13 follows preserved 78-stage original campaign")
	if GameData.stage_count() != 91:
		_finish()
		return
	var save := SaveStore.new(case_root)
	var world: Dictionary = save.load_state()
	var player := Player.new(world.player, func() -> String: return TODAY)
	for n: int in range(1, 61):
		_check(player.claim_stage(n).ok, "sequential receipt through " + str(n))
	var prologue := player.unseen_epilogues()
	_check(prologue.size() == 1 and prologue[0].stage == 60 and OLD_FLAG == "epilogue:" + prologue[0].id,
		"stage 60 has the original independent ending")
	_check(player.frontier_story_pending() and player.max_open_stage() == 60 and
		player.claim_stage(61).reason == "epilogue_pending", "stage 60 keeps original acknowledgement gate")
	_check(save.save_state(world) == OK and SaveStore.new(case_root).load_state().version == 4, "60 still writes v4")
	var core_bytes := _bytes(case_root)
	player.see(OLD_FLAG)
	_check(player.claim_stage(61).ok and save.save_state(world) == OK, "original acknowledgement opens stage 61")
	_check(SaveStore.new(case_root).load_state().version == 5 and _bytes(case_root, SaveStore.BACKUP) == core_bytes,
		"61 preserves exact v4 backup and writes v5")
	for n: int in range(62, 77):
		_check(player.claim_stage(n).ok, "sequential receipt through " + str(n))
	_check(player.state.claimed == 76 and player.unseen_epilogues().is_empty() and player.max_open_stage() == 77,
		"76 opens 77 only; no space ending yet")
	# Carry real earned gear IDs/tiers alongside nonzero bank and side-mode progress.
	_check(player.equip("bap", "collar", "tin-collar", 2).ok, "equip a valid earned tier-2 item")
	player.state.tower_cleared = 4
	player.state.coins = 17
	player.state.treats = 6
	player.state.weekly_last_paid = 2980
	player.state.imported = true
	for dog: String in player.unseen_stories():
		player.see("story:" + dog)
	_check(player.refresh_day().replays == 0, "daily replay ledger starts empty")
	world.formation = [17, 16, 27, 19, 18]
	world.speed = 4
	_check(save.save_state(world) == OK, "save exact v5 stage 76 with bank, gear and settings")
	_export_case("clear76")
	var old_bytes := _bytes(case_root)
	var restored := SaveStore.new(case_root).load_state()
	_check(restored.player == player.state and restored.formation == world.formation and
		restored.speed == 4 and _bytes(case_root) == old_bytes, "load v5 stage 76 read-only without pruning")

	var expected: Dictionary = player.state.duplicate(true)
	_check(player.claim_stage(78).reason == "order" and player.replay_reward(77).reason == "not_cleared" and
		player.state == expected, "skip and replay before clear are atomic no-ops")
	for n: int in [77, 78]:
		var rice := 1640 if n == 77 else 1660
		var first := player.claim_stage(n)
		_check(first.ok and first.reward == {"rice": rice, "stone": 10, "shards": {}, "item": "", "tier": 0, "dog": ""},
			"first-clear reward exact, with no shards/dog/item, at " + str(n))
		expected.claimed = n
		expected.rice += rice
		expected.stone += 10
		_check(player.state == expected, "first clear changes only claimed, rice, stone at " + str(n))
		_check(player.claim_stage(n).reason == "claimed" and player.state == expected, "duplicate first reward is a no-op")
		_check(save.save_state(world) == OK and _bytes(case_root, SaveStore.BACKUP) == old_bytes,
			"save rotates exact predecessor bytes at " + str(n))
		old_bytes = _bytes(case_root)
		var reload_store := SaveStore.new(case_root)
		var loaded := reload_store.load_state()
		_check(reload_store.last_load_status == "ok" and loaded.version == 5 and loaded.player == expected and
			loaded.formation == world.formation and loaded.speed == 4 and _bytes(case_root) == old_bytes,
			"v5 fresh decoder preserves balances, tiered gear and formation at " + str(n))
		_export_case("clear77" if n == 77 else "unread78")

	var daily_copy := Player.new(player.state.duplicate(true), func() -> String: return TODAY)
	var chest := daily_copy.claim_daily("chest", TODAY)
	_check(chest.ok and chest.reward.rice == 3900 and daily_copy.daily_status().basis == 60,
		"actual first-day chest at 78 still snapshots only the capped stage-60 basis")
	var pending := player.unseen_epilogues()
	_check(pending.size() == 1 and pending[0].stage == 78 and pending[0].id == SPACE_ID and
		not pending[0].text.is_empty() and player.max_open_stage() == 78, "stage 78 has a distinct finite pending ending")
	_check(OLD_FLAG in player.state.seen and SPACE_FLAG not in player.state.seen and
		player.frontier_story_pending() and player.claim_stage(79).reason == "epilogue_pending", "ending 78 gates only the new home-side errand; 60 stays acknowledged")
	var reopen := SaveStore.new(case_root)
	world = reopen.load_state()
	player = Player.new(world.player, func() -> String: return TODAY)
	_check(player.unseen_epilogues() == pending, "unread ending survives new SaveStore/Player")
	player.see(SPACE_FLAG)
	player.see(SPACE_FLAG)
	expected.seen.append(SPACE_FLAG)
	_check(player.state == expected and player.unseen_epilogues().is_empty(), "idempotent acknowledgement changes only seen")
	_check(reopen.save_state(world) == OK and _bytes(case_root, SaveStore.BACKUP) == old_bytes,
		"acknowledgement keeps exact unread backup bytes")
	_export_case("read78")
	var ack := SaveStore.new(case_root).load_state()
	player = Player.new(ack.player, func() -> String: return TODAY)
	_check(player.state == expected and player.unseen_epilogues().is_empty() and
		player.state.seen.count(SPACE_FLAG) == 1 and player.max_open_stage() == 79,
		"ack survives reopen exactly once; replay and optional first restoration stage available")

	for n: int in [77, 78, 78, 78, 78, 78, 78, 78, 78, 78]:
		var rice := 492 if n == 77 else 498
		var replay := player.replay_reward(n)
		_check(replay.ok and replay.reward == {"rice": rice, "stone": 3}, "replay payout and no side rewards at " + str(n))
		expected.rice += rice
		expected.stone += 3
		expected.days.back().replays += 1
		_check(player.state == expected and player.unseen_epilogues().is_empty(), "replay changes only currency and quota")
	_check(player.replay_reward(78).reason == "cap" and player.replay_reward(79).reason == "not_cleared" and
		player.state == expected, "eleventh replay and stage 79 are no-ops")
	_finish()


func _finish() -> void:
	if DirAccess.dir_exists_absolute(case_root):
		for file: String in DirAccess.get_files_at(case_root):
			DirAccess.remove_absolute(case_root.path_join(file))
		DirAccess.remove_absolute(case_root)
	print("%s Z-S save/reward: %d/%d checks" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(int(failures != 0))
