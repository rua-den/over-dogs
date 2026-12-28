extends SceneTree
## Exact old public patch023/024/025 rollback against newly earned M91 receipt or
## interrupted stock SaveStore bytes. Valid future in ANY slot must refuse all
## writes/erase, even when candidate cold loader preferred intact old main.
const STOPS:=["tmp_partial","tmp_written","tmp_verified","backup_removed","main_rotated","tmp_promoted"]
var checks:int=0
var failures:int=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("ROLLBACK_FAIL ",msg)
	return ok
func manifest(dir:String)->Dictionary:
	var out:Dictionary={}
	for f:String in DirAccess.get_files_at(dir):out[f]=FileAccess.get_sha256(dir.path_join(f))
	return out
func copy_slots(src:String,dst:String)->bool:
	if DirAccess.make_dir_recursive_absolute(dst)!=OK:return false
	for f:String in DirAccess.get_files_at(src):
		if DirAccess.copy_absolute(src.path_join(f),dst.path_join(f))!=OK:return false
	return true
func one(src:String,dst:String,expect_newer:bool,label:String)->void:
	if not ck(copy_slots(src,dst),"isolated exact rollback copy "+label):return
	var before:=manifest(dst);var st:=SaveStore.new(dst);var s:=st.load_state()
	ck(manifest(dst)==before,"cold old reader doesn't mutate any bytes "+label)
	if expect_newer:
		ck(st.last_load_status=="newer","old stage-count guard detects valid future envelope "+label)
		ck(st.save_state(s)==ERR_UNAVAILABLE,"old save code ERR_UNAVAILABLE "+label)
		ck(st.erase()==ERR_UNAVAILABLE,"old erase refuses future slot "+label)
		ck(manifest(dst)==before,"exact all old MAIN/TEMP/BAK files byte preserved "+label)
	else:
		ck(st.last_load_status in ["ok","recovered"] and s.player.claimed==90,"incomplete tmp does not invent future committed receipt "+label)
		# No write/erase attempted where only a partial invalid tmp exists: safe old
		# state is expected; not a claim that old valid save can never be changed.
	print("OLD_ROLLBACK ",label," status=",st.last_load_status," future=",expect_newer," all_bytes_same=",manifest(dst)==before)
func run()->void:
	var a:=OS.get_cmdline_user_args()
	if a.size()!=2 or not a[0].begins_with("/tmp/overdogs-c16-qa-save-") or not a[1].begins_with("/tmp/overdogs-c16-qa-rollback-"):quit(2);return
	if not ck(GameData.stage_count()==90 and GameData.stage(91).is_empty(),"exact old product stage coverage"):quit(1);return
	for stop:String in STOPS:
		one(a[0].path_join("interrupt-"+stop),a[1].path_join(stop),stop!="tmp_partial",stop)
	# Candidate normal recovered retry holds exact actual M91 v5 MAIN+BACKUP.
	one(a[0].path_join("retry-tmp_promoted"),a[1].path_join("normal-earned"),true,"normal-earned-M91")
	# Each exact valid future envelope in ANY slot, with other slots old.
	for slot:String in [SaveStore.MAIN,SaveStore.TEMP,SaveStore.BACKUP]:
		var src:=a[1].path_join("explicit-source-"+slot)
		DirAccess.make_dir_recursive_absolute(src)
		for name:String in [SaveStore.MAIN,SaveStore.TEMP,SaveStore.BACKUP]:
			var source:String=a[0].path_join("fixture-new" if name==slot else "fixture-old").path_join(SaveStore.MAIN)
			if DirAccess.copy_absolute(source,src.path_join(name))!=OK:quit(1);return
		one(src,a[1].path_join("explicit-"+slot),true,"explicit-future-"+slot)
	print("%s C16_OLD_ROLLBACK_QA %d/%d old stage count90; actual save files untouched"%["PASS" if failures==0 else "FAIL",checks-failures,checks])
	quit(0 if failures==0 else 1)
