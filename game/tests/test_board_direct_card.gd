extends SceneTree
## Actual standalone and external Board inspector ownership/lifecycle.
const Board := preload("res://ui/board.gd")
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func ck(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL direct card ",why)
func frames() -> void:
	for i: int in 8: await process_frame
func run() -> void:
	root.size=Vector2i(320,568)
	var host:=VBoxContainer.new()
	host.theme=Board.UiTheme.make()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var standalone:=Board.new()
	host.add_child(standalone)
	await frames()
	var internal:=standalone.card
	var iid:=internal.get_instance_id()
	ck(internal.get_parent()==standalone and internal.is_inside_tree() and not standalone._card_external,"standalone card still child")
	standalone.show_card("Unit skill","Actual inspector text",true)
	await frames()
	ck(internal.visible and standalone._card_title.text=="Unit skill" and standalone._card_text.text=="Actual inspector text","standalone inspector updates")
	ck(standalone.get_global_rect().encloses(internal.get_global_rect()),"standalone card is on Board")
	standalone.queue_free()
	await frames()
	ck(not is_instance_id_valid(iid),"standalone owns and disposes its card")
	var header:=Label.new()
	header.text="Header"
	host.add_child(header)
	var board:=Board.new(true)
	var original:=board.card
	var id:=original.get_instance_id()
	var title:=board._card_title
	var details:=board._card_text
	var counter: Array[int]=[0,0]
	original.tree_entered.connect(func() -> void:counter[0]+=1)
	original.tree_exiting.connect(func() -> void:counter[1]+=1)
	ck(original.get_parent()==null and original.owner==null and not original.is_inside_tree() and not original.visible,"external inspector is born unattached, never a Board child")
	ck(board._card_external and original.size_flags_horizontal==Control.SIZE_EXPAND_FILL and original.size_flags_vertical==Control.SIZE_FILL,"same external layout mode before attachment")
	host.add_child(board)
	ck(original.get_parent()==null and counter==[0,0],"adding Board does not mount or detach its card")
	host.add_child(board.card)
	ck(board.card==original and original.get_instance_id()==id and original.get_parent()==host and original.get_index()==board.get_index()+1,"first parent is correct host, same identity and sibling order")
	ck(counter==[1,0] and original.owner==null and not original.is_queued_for_deletion(),"single tree entry, no intermediate exit or deletion")
	var footer:=Label.new()
	footer.text="Footer"
	host.add_child(footer)
	await frames()
	board.show_card("Opponent skill","Full opponent detail",false)
	await frames()
	ck(original.visible and board._card_title==title and board._card_text==details and title.text=="Opponent skill" and details.text=="Full opponent detail","same inspector children receive updates")
	ck(root.get_visible_rect().encloses(original.get_global_rect()) and not original.get_global_rect().intersects(board.get_global_rect()),"external skill card outside the grid and inside viewport")
	ck(original.get_index()<footer.get_index() and original.get_index()>board.get_index(),"same sibling order")
	original.hide()
	ck(not original.visible,"same hidden path")
	# Deleting only Board while its sibling is still owned by the host must
	# not destroy the mounted sibling or detach it on behalf of the host.
	board.queue_free()
	await frames()
	ck(is_instance_id_valid(id) and original.get_parent()==host and counter==[1,0],"Board does not own mounted external sibling")
	host.queue_free()
	await frames()
	ck(not is_instance_id_valid(id) and counter==[1,1],"host tears down mounted sibling once")
	var orphan:=Board.new(true)
	var oid:=orphan.card.get_instance_id()
	ck(is_instance_id_valid(oid) and orphan.card.get_parent()==null,"unmounted external fixture initially valid")
	orphan.free()
	ck(not is_instance_id_valid(oid),"aborted construction cleans up unmounted card")
	print("DIRECT_CARD ",checks-failures,"/",checks)
	print("PASS board direct card" if failures==0 else "FAIL board direct card "+str(failures))
	quit(0 if failures==0 else 1)
