extends SceneTree
## Independent native get_image() proof of every individual base and mip payload, including alpha.
func digest(bytes:PackedByteArray)->String:
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish().hex_encode()
func info(path:String)->Dictionary:
	var tex:=CompressedTexture2D.new()
	if tex.load(path)!=OK:return {"error":"ctex load"}
	var im:=tex.get_image()
	if im==null or im.is_empty() or im.is_compressed():return {"error":"actual CPU pixels unavailable"}
	var data:=im.get_data()
	var levels:Array=[]
	var count:=im.get_mipmap_count()
	for i:int in range(count+1):
		var begin:int=0 if i==0 else im.get_mipmap_offset(i)
		var end:int=data.size() if i==count else im.get_mipmap_offset(i+1)
		if begin<0 or end<=begin or end>data.size():return {"error":"invalid real mip offset","level":i}
		levels.append({"level":i,"offset":begin,"size":end-begin,"width":maxi(1,im.get_width()>>i),"height":maxi(1,im.get_height()>>i),"sha":digest(data.slice(begin,end))})
	return {"size":[im.get_width(),im.get_height()],"format":im.get_format(),"mipmap_count":count,"all_bytes":data.size(),"all_mips_sha":digest(data),"levels":levels}
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1:quit(2);return
	var rootdir:=args[0]
	var dirs:=DirAccess.get_directories_at(rootdir)
	var names:=DirAccess.get_files_at(rootdir+"/base")
	var count:=0
	var fails:=0
	if names.size()!=299 or dirs.size()!=4 or not dirs.has("base") or not dirs.has("candidate-1") or not dirs.has("candidate-2") or not dirs.has("candidate-3"):quit(3);return
	for n:String in names:
		if not n.ends_with(".ctex"):fails+=1;continue
		var b:=info(rootdir+"/base/"+n)
		var exact:=not b.has("error")
		var alternatives:Dictionary={}
		for d:String in dirs:
			if d=="base":continue
			var c:=info(rootdir+"/"+d+"/"+n)
			alternatives[d]=c
			exact=exact and not c.has("error") and c==b
		count+=1
		if not exact:fails+=1
		print("PIXELS ",JSON.stringify({"name":n,"base":b,"variants":alternatives,"exact":exact}))
	print("INDEPENDENT_NATIVE_TEXTURES ",count," mismatch ",fails)
	quit(0 if count==299 and fails==0 else 1)
