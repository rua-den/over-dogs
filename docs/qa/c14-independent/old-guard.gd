extends SceneTree
func _init()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or not args[0].begins_with("/tmp/overdogs-c14-qa-native-") or not args[1].begins_with("/tmp/overdogs-c14-qa-reverse"):quit(2);return
	var good:=0
	for n in [83,86]:
		var src:=str(args[0]).path_join("after-%d.json"%n)
		var dir:=str(args[1]).path_join(str(n))
		DirAccess.make_dir_recursive_absolute(dir)
		var file:=dir.path_join("save.json")
		if DirAccess.copy_absolute(src,file)!=OK:quit(2);return
		var before:=FileAccess.get_sha256(file)
		var store:=SaveStore.new(dir)
		var st:=store.load_state()
		var rejected:=store.save_state(st)
		var denied_erase:=store.erase()
		if denied_erase!=ERR_UNAVAILABLE:quit(3);return
		var after:=FileAccess.get_sha256(file)
		var names:=DirAccess.get_files_at(dir)
		print("REVERSE_GUARD claimed=",n," old_count=",GameData.stage_count()," load_status=",store.last_load_status," write_code=",error_string(rejected)," same_bytes=",before==after," file_count=",names.size()," SHA256=",before)
		if GameData.stage_count()==82 and before==after and store.last_load_status=="newer" and rejected==ERR_UNAVAILABLE and names.size()==1:good+=1
	quit(0 if good==2 else 1)
