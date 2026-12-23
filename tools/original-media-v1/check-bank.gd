# Headless Godot 4 consumer test. Args: absolute path to public audio directory.
extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var path = OS.get_cmdline_user_args()[0]
	var data = JSON.parse_string(FileAccess.get_file_as_string(path.path_join("manifest.json")))
	if typeof(data) != TYPE_DICTIONARY or data.size()!=10:
		printerr("Missing bank"); quit(1); return
	var b := AudioServer.bus_count
	AudioServer.add_bus(b)
	AudioServer.set_bus_name(b, "OriginalMediaQA")
	var capture := AudioEffectCapture.new()
	capture.buffer_length=0.25
	AudioServer.add_bus_effect(b,capture)
	var player:=AudioStreamPlayer.new()
	root.add_child(player)
	player.bus="OriginalMediaQA"
	for id in data:
		var rec=data[id]
		var s=AudioStreamOggVorbis.load_from_file(path.path_join(rec.file))
		if s==null or abs(s.get_length()-float(rec.frames)/rec.sample_rate)>0.05:
			printerr("Length/decode error: ",id);quit(1);return
		s.loop=rec.loop
		capture.clear_buffer()
		player.stream=s
		player.play()
		await create_timer(.135).timeout
		var available=capture.get_frames_available()
		var pcm=capture.get_buffer(available)
		var peak:=0.0
		for x in pcm: peak=maxf(peak,maxf(absf(x.x),absf(x.y)))
		if peak<.001:
			printerr("No mixed PCM: ",id);quit(1);return
		print("%s; seconds=%.3f; frames=%d; peak=%.4f; loop=%s"%[id,s.get_length(),available,peak,s.loop])
		player.stop()
	await create_timer(.40).timeout
	player.stream=null
	player.free()
	await create_timer(.4).timeout
	AudioServer.remove_bus(b)
	await process_frame
	await process_frame
	print("PASS: 10 authored Ogg streams decoded and mixed in Godot.")
	quit(0)
