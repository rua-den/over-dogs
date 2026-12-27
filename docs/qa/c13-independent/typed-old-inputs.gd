extends SceneTree
func _init():
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256)
	for i in range(1,79):
		var st:=Progression.stage_for_battle(i)
		if typeof(st.id)!=TYPE_INT or st.id!=i:printerr("BAD_ID ",i);quit(1);return
		h.update(var_to_bytes(st))
	print("OLD78_TYPE_AWARE_SERIALIZED_STAGE_HASH ",h.finish().hex_encode()," 78/78 integer IDs")
	quit(0)
