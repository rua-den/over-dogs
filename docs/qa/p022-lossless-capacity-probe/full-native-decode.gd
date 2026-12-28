extends SceneTree
func decode(path:String)->Dictionary:
	var tex:=CompressedTexture2D.new()
	if tex.load(path)!=OK:return {"load_error":true}
	var im:=tex.get_image()
	if im==null:return {"image_error":true}
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(im.get_data())
	return {"size":[im.get_width(),im.get_height()],"format":im.get_format(),"mips":im.get_mipmap_count(),"bytes":im.get_data().size(),"decoded_sha256":h.finish().hex_encode(),"compressed_image":im.is_compressed()}
func _initialize()->void:
	var dir:="/tmp/overdogs-capacity-probe/full/decode"
	var n:=0
	var diff:=0
	for name in DirAccess.get_files_at(dir+"/base"):
		var a:=decode(dir+"/base/"+name)
		var b:=decode(dir+"/variant/"+name)
		n+=1
		if a!=b:diff+=1
		print("DECODE ",JSON.stringify({"name":name,"baseline":a,"variant":b,"all_mips_exact":a==b}))
	print("COMPLETE ",n," mismatch ",diff)
	quit(0)
