extends SceneTree
## The actual Godot 4.8 Web JS BOOL bridge can return a GDScript int.
## The Board constructor must normalize that value before building children.
const Board := preload("res://ui/board.gd")
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func ck(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL Web motion preference ",why)
func run() -> void:
	var object := RefCounted.new()
	# No implicit conversion of floats, strings, containers or objects.
	var cases: Array = [
		[true,true,"bool true"],[false,false,"bool false"],
		[0,false,"int zero"],[1,true,"int one"],[2,true,"int nonzero"],[-1,true,"int negative"],
		[null,false,"nil"],[0.0,false,"float zero"],[1.0,false,"float one"],[-1.0,false,"float nonzero"],
		["",false,"empty string"],["true",false,"true string"],["1",false,"numeric string"],
		[[],false,"empty array"],[[1],false,"array"],[{},false,"dictionary"],[{"x":true},false,"nonempty dictionary"],
		[PackedByteArray([1]),false,"packed array"],[object,false,"object"],
	]
	for pair: Array in cases:
		var actual: Variant=Board._web_motion_preference(pair[0])
		ck(actual is bool and actual==pair[1],str(pair[2]))
	# Real native Board construction retains default and materializes every
	# previously missing layer, cell, and card. Actual Web cases run in CI.
	var board:=Board.new()
	root.add_child(board)
	await process_frame
	ck(not board.reduce_contact_motion,"native constructor preserves normal default")
	ck(board._overlay!=null and board._units_layer!=null and board._terrain_marks!=null and board._fx_layer!=null and board._buttons_layer!=null,"all Board layers built")
	ck(board.cell_buttons.size()==30 and board.card!=null and board.card.get_parent()==board,"all cells and original inspector built")
	ck(board._card_title!=null and board._card_text!=null and board.banner!=null,"all original labels built")
	board.queue_free()
	await process_frame
	print("WEB_MOTION_PREFERENCE ",checks-failures,"/",checks)
	print("PASS Web motion preference" if failures==0 else "FAIL Web motion preference "+str(failures))
	quit(0 if failures==0 else 1)
