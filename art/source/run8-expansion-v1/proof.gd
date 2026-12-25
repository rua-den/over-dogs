extends SceneTree
## Run in a throwaway Godot project with manifest.json and atlas/*.png; no live dog/save.
func _init() -> void:
    call_deferred("verify")
func no(msg: String) -> void:
    printerr(msg)
    quit(1)
func verify() -> void:
    var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://manifest.json"))
    var s := AnimatedSprite2D.new()
    var all := {}
    var resource := SpriteFrames.new()
    root.add_child(s)
    s.sprite_frames=resource
    s.centered=false
    s.offset=Vector2(-int(m.pivot[0]),-int(m.pivot[1]))
    s.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    var grand := 0
    for name_ in m.direction_order:
        var d := String(name_)
        var a=load("res://atlas/%s.png" % d) as Texture2D
        if a == null or a.get_size()!=Vector2(1536,128):
            no("bad atlas "+d);return
        var id := StringName("run_"+d)
        resource.add_animation(id)
        resource.set_animation_speed(id,1000)
        resource.set_animation_loop(id,true)
        var pixels=a.get_image()
        for i in 12:
            var part:=AtlasTexture.new()
            part.atlas=a;part.region=Rect2(i*128,0,128,128)
            resource.add_frame(id,part,float(m.timings_ms[i]))
            var img=pixels.get_region(Rect2i(i*128,0,128,128))
            var check=HashingContext.new();check.start(HashingContext.HASH_SHA256);check.update(img.get_data())
            var key=check.finish().hex_encode()
            if all.has(key) or img.get_used_rect().size.x<8:
                no("duplicate/empty "+d+" "+str(i));return
            all[key]=true
        s.stop();s.play(id)
        var seen:={}
        var prev:=-1
        var wrapped:=false
        for t in 220:
            await process_frame
            seen[s.frame]=true
            if prev>s.frame:wrapped=true
            prev=s.frame
            if seen.size()==12 and wrapped:break
        if seen.size()!=12 or not wrapped:
            no("playback failed "+d+" "+str(seen));return
        grand+=12
        print("PASS ",d,": 12 source-derived unique decoded frames and complete native loop at prescribed durations ",m.timings_ms, " pivot=",s.offset)
    if grand!=96 or all.size()!=96:
        no("not 96 unique");return
    print("PASS ",m.id," 8/8 timed loops, 96/96 decoded distinct frames, Linux Godot: source proof only.")
    quit(0)
