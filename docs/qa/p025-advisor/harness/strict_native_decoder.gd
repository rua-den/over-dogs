extends SceneTree
func capture(path:String)->Dictionary:
	var tex:=CompressedTexture2D.new()
	if tex.load(path)!=OK: return {"error":"load"}
	var im:=tex.get_image()
	if im==null or im.is_empty(): return {"error":"image"}
	var data:PackedByteArray=im.get_data()
	if data.is_empty():return {"error":"bytes"}
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256);h.update(data)
	var levels:Array=[]
	for m in range(im.get_mipmap_count()+1):
		var start=im.get_mipmap_offset(m)
		var end=im.get_mipmap_offset(m+1) if m<im.get_mipmap_count() else data.size()
		if start<0 or end<=start or end>data.size():return {"error":"mip bounds"}
		var chunk=data.slice(start,end)
		var k:=HashingContext.new()
		k.start(HashingContext.HASH_SHA256);k.update(chunk)
		levels.append({"level":m,"w":maxi(1,im.get_width()>>m),"h":maxi(1,im.get_height()>>m),"bytes":chunk.size(),"sha":k.finish().hex_encode()})
	return {"size":[im.get_width(),im.get_height()],"format":im.get_format(),"compressed":im.is_compressed(),"mip_count":im.get_mipmap_count(),"total_bytes":data.size(),"sha":h.finish().hex_encode(),"levels":levels}
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	assert(args.size()==2)
	var dir:=args[0]
	var out:=FileAccess.open(args[1],FileAccess.WRITE)
	var files=DirAccess.get_files_at(dir+"/base")
	var other=DirAccess.get_files_at(dir+"/candidate")
	files.sort(); other.sort()
	if files!=other or files.size()!=298:
		printerr("incorrect extracted CTEX sets");quit(2);return
	var fails:=0
	var levels:=0
	for f in files:
		var a=capture(dir+"/base/"+f)
		var b=capture(dir+"/candidate/"+f)
		var ok=not a.has("error") and not b.has("error") and a==b
		if not ok:fails+=1
		levels+=a.get("levels",[]).size()
		out.store_line(JSON.stringify({"name":f,"same":ok,"old":a,"new":b}))
	print("ADVISOR_NATIVE CTEX ", files.size()-fails, "/",files.size(),", levels ",levels,", errors ",fails)
	quit(1 if fails>0 else 0)
