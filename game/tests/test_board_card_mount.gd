extends SceneTree
## Preserve the same inspector identity, local geometry, content and lifecycle
## when moving it from standalone Board to its external Battle container.
const Board := preload("res://ui/board.gd")
const Battle := preload("res://ui/battle_screen.gd")
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()
func ck(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL card mount ",why)
func frames() -> void:
	for i: int in 8: await process_frame

func run() -> void:
	root.size=Vector2i(320,568)
	var host:=VBoxContainer.new()
	host.theme=Board.UiTheme.make()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var header:=Label.new()
	header.text="Existing header"
	host.add_child(header)
	var board:=Board.new()
	host.add_child(board)
	await frames()
	var original:=board.card
	var id:=original.get_instance_id()
	var title:=board._card_title
	var details:=board._card_text
	ck(original.get_parent()==board and original.owner==null and not original.visible,"standalone constructed ownerless hidden inspector")
	board.show_card("Unit skill","Actual inspector text",true)
	await frames()
	ck(original.visible and title.text=="Unit skill" and details.text=="Actual inspector text","standalone inspector remains functional")
	ck(board.get_global_rect().encloses(original.get_global_rect()),"standalone inspector inside Board")
	original.hide()
	var local_position:=original.position
	var local_size:=original.size
	var counters: Array[int]=[0,0]
	original.tree_exiting.connect(func() -> void:counters[0]+=1)
	original.tree_entered.connect(func() -> void:counters[1]+=1)
	board.mount_card(host)
	ck(board.card==original and original.get_instance_id()==id and original.get_parent()==host and original.get_index()==board.get_index()+1,"same original card appended after Board")
	ck(original.owner==null and not original.visible and original.position==local_position and original.size==local_size,"same owner, local geometry, and visibility immediately after mount")
	ck(board._card_title==title and board._card_text==details and title.text=="Unit skill" and details.text=="Actual inspector text","same content hierarchy and values")
	ck(counters==[1,1] and not original.is_queued_for_deletion(),"exact exit and enter, no destruction")
	ck(board._card_external and original.size_flags_horizontal==Control.SIZE_EXPAND_FILL and original.size_flags_vertical==Control.SIZE_FILL,"same external layout sizing")
	var footer:=Label.new()
	footer.text="Existing footer"
	host.add_child(footer)
	await frames()
	board.show_card("Opponent skill","Full opponent detail",false)
	await frames()
	ck(original.visible and title.text=="Opponent skill" and details.text=="Full opponent detail","external card retains actual update path")
	ck(root.get_visible_rect().encloses(original.get_global_rect()) and not original.get_global_rect().intersects(board.get_global_rect()),"external inspector entirely visible outside Board")
	ck(original.get_index()<footer.get_index() and original.get_index()>board.get_index(),"same sibling order")
	board.card.hide()
	await frames()
	ck(not original.visible,"same hide path")
	host.queue_free()
	await frames()
	ck(not is_instance_id_valid(id) and counters[0]==2 and counters[1]==1,"normal parent teardown disposes inspector once")
	print("CARD_MOUNT ",checks-failures,"/",checks)
	print("PASS board card mount" if failures==0 else "FAIL board card mount "+str(failures))
	quit(0 if failures==0 else 1)
