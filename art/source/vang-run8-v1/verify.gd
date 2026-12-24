extends SceneTree
func _init() -> void:
    call_deferred("_verify")
func fail(message: String) -> void:
    printerr(message); quit(1)
func _verify() -> void:
    var data = JSON.parse_string(FileAccess.get_file_as_string("res://manifest.json"))
    if typeof(data) != TYPE_DICTIONARY:
        fail("manifest unreadable"); return
    var res = load("res://sample.tres") as SpriteFrames
    if res == null:
        fail("SpriteFrames could not load"); return
    var dog := AnimatedSprite2D.new()
    root.add_child(dog)
    dog.sprite_frames = res
    dog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    dog.offset = Vector2(-64, -119)
    dog.centered = false
    for d in data.facing_order:
        var anim = StringName("run_" + str(d))
        if !res.has_animation(anim) or res.get_frame_count(anim) != 12 or !res.get_animation_loop(anim):
            fail("bad sequence " + str(d)); return
        dog.play(anim)
        var decoded := {}
        for i in 12:
            dog.frame = i
            var tex = res.get_frame_texture(anim,i) as AtlasTexture
            if tex == null or tex.region != Rect2(i*128,0,128,128):
                fail("incorrect region " + str(d)); return
            var pixels = tex.atlas.get_image().get_region(Rect2i(i*128,0,128,128))
            if pixels.get_used_rect().size.x < 12:
                fail("empty or invalid decoded cell"); return
            var digest = HashingContext.new(); digest.start(HashingContext.HASH_SHA256);digest.update(pixels.get_data())
            var key = digest.finish().hex_encode()
            if decoded.has(key):
                fail("duplicate decoded pose " + str(i) + " in " + str(d)); return
            decoded[key]=true
        dog.stop()
        dog.play(anim)
        var visited := {}
        var previous: int = -1
        var wrapped := false
        for tick in 140:
            await process_frame
            var index: int = dog.frame
            visited[index] = true
            if previous >= 0 and index < previous:
                wrapped = true
            previous = index
            if wrapped and visited.size() == 12:
                break
        if not wrapped or visited.size() != 12:
            fail("did not observe complete 12-frame playback loop: " + str(d) + " " + str(visited)); return
        print("PASS Godot direction ",d,": 12 unique decoded poses, atlas regions and complete live playback loop")
    print("PASS ",data.facing_order.size(),"/8 candidate direction(s); static art and orientation require visual review")
    if data.facing_order.size()==8:
        var scene = load("res://preview.tscn").instantiate()
        root.add_child(scene)
        var vectors=[Vector2.RIGHT,Vector2(1,1),Vector2.DOWN,Vector2(-1,1),Vector2.LEFT,Vector2(-1,-1),Vector2.UP,Vector2(1,-1)]
        var names=["e","se","s","sw","w","nw","n","ne"]
        if scene.dogs.size()!=9: fail("native preview missing sprite"); return
        for i in 8:
            if scene.heading_of(vectors[i])!=names[i]: fail("native preview heading mismatch"); return
        print("PASS actual private F5 scene instantiated, 8 compass mappings + 9 sprite instances")
        scene.queue_free()
    dog.queue_free(); quit(0)

