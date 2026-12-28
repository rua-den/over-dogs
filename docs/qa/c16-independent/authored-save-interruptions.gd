extends SceneTree
## Independent exact real receipt interruption fixture. Inputs must be actual
## previously earned M90 and actual native MainScene M91 receipt, not fabricated
## progression. Stop points exercise stock SaveStore I/O, not battle outcomes.
const STOPS:=["tmp_partial","tmp_written","tmp_verified","backup_removed","main_rotated","tmp_promoted"]
var checks:int=0
var failures:int=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("SAVE_FAIL ",msg)
	return ok
func slot_manifest(dir:String)->Dictionary:
	var rows:Dictionary={}
	var files:=DirAccess.get_files_at(dir)
	for f:String in files:rows[f]=FileAccess.get_sha256(dir.path_join(f))
	return rows
func copy_slots(src:String,dst:String)->bool:
	if DirAccess.make_dir_recursive_absolute(dst)!=OK:return false
	for name:String in DirAccess.get_files_at(src):
		if DirAccess.copy_absolute(src.path_join(name),dst.path_join(name))!=OK:return false
	return true
func load_fixture(src:String,dst:String)->Dictionary:
	if DirAccess.make_dir_recursive_absolute(dst)!=OK or DirAccess.copy_absolute(src,dst.path_join(SaveStore.MAIN))!=OK:return {}
	var store:=SaveStore.new(dst)
	var s:=store.load_state()
	if store.last_load_status!="ok":return {}
	return s
func run()->void:
	var a:=OS.get_cmdline_user_args()
	if a.size()!=3 or not a[2].begins_with("/tmp/overdogs-c16-qa-save-") or not FileAccess.file_exists(a[0]) or not FileAccess.file_exists(a[1]):quit(2);return
	var root_dir:String=a[2]
	var old_hash:=FileAccess.get_sha256(a[0]);var new_hash:=FileAccess.get_sha256(a[1])
	var old:=load_fixture(a[0],root_dir.path_join("fixture-old"))
	var fresh:=load_fixture(a[1],root_dir.path_join("fixture-new"))
	if not ck(not old.is_empty() and not fresh.is_empty(),"read both actual native fixture envelopes"):quit(1);return
	var before:=Player.new(old.player);var after:=Player.new(fresh.player)
	if not ck(before.state.claimed==90 and after.state.claimed==91 and before.state.team==after.state.team and before.state.dogs==after.state.dogs,"matching actual old owned cohort and one earned stage"):quit(1);return
	ck(after.state.rice-before.state.rice==1920 and after.state.stone-before.state.stone==10,"canonical actual M91 first receipt")
	ck(fresh.battles==old.battles+1,"actual recorded one M91 completed battle")
	ck(SaveStore.version_for_progress(after.state.claimed)==5,"permanent v5 schema")
	var report:Array=[]
	for stop:String in STOPS:
		var d:=root_dir.path_join("interrupt-"+stop)
		DirAccess.make_dir_recursive_absolute(d)
		if not ck(DirAccess.copy_absolute(a[0],d.path_join(SaveStore.MAIN))==OK and DirAccess.copy_absolute(a[0],d.path_join(SaveStore.BACKUP))==OK,"create exact prior main/backup"):continue
		var st:=SaveStore.new(d);var prior:=st.load_state()
		if not ck(prior==old and st.last_load_status=="ok","actual old prior native receipt loaded "+stop):continue
		st.stop_after=stop
		if not ck(st.save_state(fresh)==ERR_SKIP,"actual interruption hook reached "+stop):continue
		var interrupted:=slot_manifest(d)
		var cold:=SaveStore.new(d);var got:=cold.load_state()
		var expect_fresh:bool=stop in ["main_rotated","tmp_promoted"]
		ck(got==(fresh if expect_fresh else old),"exact atomic old or earned new state "+stop)
		ck(slot_manifest(d)==interrupted,"read-only cold recovery does not mutate interrupted bytes "+stop)
		var retry_dir:=root_dir.path_join("retry-"+stop)
		if not ck(copy_slots(d,retry_dir),"copy fault evidence into disposable retry "+stop):continue
		var retry:=SaveStore.new(retry_dir);retry.load_state()
		ck(retry.save_state(fresh)==OK,"same earned exact state can be persisted on retry "+stop)
		var reopened:=SaveStore.new(retry_dir)
		var settled:=reopened.load_state()
		ck(settled==fresh and reopened.last_load_status=="ok","retry settles exactly once, no lost gear/currency "+stop)
		var settled_player:=Player.new(settled.player)
		var wallet:=var_to_bytes(settled_player.state)
		ck(not settled_player.claim_stage(91).ok and var_to_bytes(settled_player.state)==wallet,"already claimed no-proof replay cannot pay "+stop)
		report.append({"stop":stop,"read_expected":91 if expect_fresh else 90,"read_actual":got.player.claimed,"raw_rollback_files":interrupted,"retry":settled.player.claimed,"rollback_guard_required":stop!="tmp_partial"})
		print("INTERRUPTION ",JSON.stringify(report.back()))
	ck(report.size()==6 and FileAccess.get_sha256(a[0])==old_hash and FileAccess.get_sha256(a[1])==new_hash,"all six point fixtures, immutable originals")
	var f:=FileAccess.open(root_dir.path_join("interruption-report.json"),FileAccess.WRITE)
	if f==null:quit(2);return
	f.store_string(JSON.stringify({"old":old_hash,"new":new_hash,"checks":checks,"failures":failures,"stops":report})+"\n");f.close()
	print("%s C16_SAVE_INTERRUPTION_QA %d/%d six stock stops"%["PASS" if failures==0 else "FAIL",checks-failures,checks])
	quit(0 if failures==0 else 1)
