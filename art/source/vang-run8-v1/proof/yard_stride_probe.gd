extends SceneTree
## Use inside an isolated copy of the actual game's project, not the art project.
const YardDog = preload("res://ui/screens/yard_dog.gd")
func _init() -> void:
    call_deferred("_run_probe")
func _run_probe() -> void:
    var dirs = {"s":Vector2.DOWN,"sw":Vector2(-1,1),"w":Vector2.LEFT,"nw":Vector2(-1,-1),"n":Vector2.UP,"ne":Vector2(1,-1),"e":Vector2.RIGHT,"se":Vector2(1,1)}
    var result = {"method":"Real shipped YardDog._process with deterministic .030 s ticks on an isolated game tree. Candidate poses are NOT substituted into DogView. This observes locomotion only.","directions":{}}
    for d in dirs:
        var dog = YardDog.new(); root.add_child(dog); dog.setup("vang",{}); dog.wander=true
        var start=Vector2(280,280)
        dog.place(Rect2(0,0,800,800),start)
        dog._wait = 0.0
        dog._target = start + (dirs[d] as Vector2).normalized()*160.0
        dog.run_toward(dog._target)
        var samples=[]
        var source=dog.view._clip()
        for frame in 12:
            samples.append([snappedf(dog.position.x-start.x,.00001),snappedf(dog.position.y-start.y,.00001)])
            # Advance actual locomotion and the still-four-frame visual logic at a deterministic tick.
            dog._process(.030)
            dog.view._process(.030)
        var t=dog.position-start
        if absf(t.length()-12.24)>.0004 or absf(dog.size.x-100.0)>.001 or source.ms.size()!=4:
            printerr("BAD real yard displacement/control dimensions or unexpected baseline");quit(1);return
        var sheets=load("res://ui/sprite_db.gd").get_art(dog.view.art)
        result.directions[d]={"delta_before_frame":samples,"last_displacement": [snappedf(t.x,.00001),snappedf(t.y,.00001)],"pixels_per_cycle":snappedf(t.length(),.0001),"cell_width":dog.size.x,"old_clip_facing":dog.view.facing,"old_clip_frames":source.ms.size(),"down_scale":sheets.get("down_scale",1.0),"render_pivot":[source.pivot.x,source.pivot.y],"bare":true}
        dog.free()
    print("YARD_TRACE "+JSON.stringify(result))
    print("PASS 8 real YardDog motion traces; 12x30ms=360ms, 34px/s wander, actual 100px slot. Native shipped clip remains 4-direction; not a pass of injected candidate.")
    quit(0)
