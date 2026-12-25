extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var manifest: JSON=load("res://assets/gear/vang-battle/run/manifest.json")
	var ok: bool = manifest != null and (manifest.data as Dictionary).items.size()==10
	var layer_file := "res://assets/gear/vang-battle/run/red-collar.png"
	ok=ok and ResourceLoader.exists(layer_file) and not ResourceLoader.exists("res://assets/gear/vang-battle/run/rain-coat.png")
	var view: Control=load("res://ui/screens/dog_view.gd").make("vang-battle",100,{"collar":{"item":"red-collar","tier":1}},"right")
	root.add_child(view)
	await process_frame
	view.animate=false
	view.running=true
	view._ms=90
	var plan: Dictionary=view._draw_plan()
	ok=ok and plan.body.resource_path=="res://assets/sprites/vang-battle_run.png" and plan.region==Rect2(128,256,128,128)
	ok=ok and plan.layers.size()==1 and plan.layers[0].resource_path==layer_file
	view.running=false
	plan=view._draw_plan()
	ok=ok and plan.layers.size()==1 and plan.layers[0].resource_path=="res://assets/gear/vang-battle/red-collar.png"
	view.free()
	await process_frame
	print("%s exported PCK native manifest, red collar run/idle and absent unfit coat" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
