extends SceneTree
func texture_data(path: String) -> Dictionary:
	var tex:=CompressedTexture2D.new()
	var e:=tex.load(path)
	assert(e==OK,"native CTEX load failed "+path)
	var im:=tex.get_image()
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(im.get_data())
	return {"size":[im.get_width(),im.get_height()],"format":im.get_format(),"mips":im.get_mipmap_count(),"sha256":h.finish().hex_encode(),"bytes":im.get_data().size()}
func _initialize()->void:
	var root:="/tmp/overdogs-capacity-probe"
	var names:=DirAccess.get_files_at(root+"/95/.godot/imported")
	var failures:=0
	for name in names:
		if not name.ends_with(".ctex"):continue
		var a:=texture_data(root+"/95/.godot/imported/"+name)
		for variant in ["100","method6"]:
			var b:=texture_data(root+"/"+variant+"/.godot/imported/"+name)
			var equal:=a==b
			if not equal:failures+=1
			print("COMPARE ",JSON.stringify({"name":name,"variant":variant,"baseline":a,"variant_decoded":b,"equal_all_mips":equal}))
	print("EXACT_MIPS failures=",failures)
	quit(1 if failures else 0)
