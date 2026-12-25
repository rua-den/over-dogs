extends SceneTree
## Real F5 UI, no existing-user save writes. Test explicit deterministic exchanges.
const MAIN := preload("res://ui/main.tscn")
const Buy := preload("res://meta/exchange.gd")
var app: Control
var checks:=0
var failures:=0
var path := "user://exchange_%d" % Time.get_ticks_usec()
const DAY := "2026-12-25"

func ck(condition:bool, why:String)->void:
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL shop: ",why)


func _initialize()->void:
	run.call_deferred()


func frames()->void:
	await process_frame
	await process_frame


func press(b:Button)->void:
	ck(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled,"real enabled native button")
	if is_instance_valid(b) and not b.disabled: b.pressed.emit()
	await frames()


func mount()->void:
	if app!=null: app.free()
	app=MAIN.instantiate()
	app.save_directory=path
	app.today=func()->String:return DAY
	root.add_child(app)
	await frames()


func reject(p:Player, offer: Dictionary, why:String)->void:
	var before:=p.state.duplicate(true)
	ck(not p.exchange_reward(offer).ok and p.state==before,why)


func run()->void:
	var p:=Player.new(Player.default_state(),func()->String:return DAY)
	ck(not p.exchange_quote("shard","vang").ok,"locked before stage2")
	p.claim_stage(1);p.claim_stage(2)
	p.state.coins=80;p.state.treats=3
	var offer:=p.exchange_quote("shard","muc")
	ck(offer.ok and offer.cost==10 and offer.gain==1,"fixed chosen-shard price")
	for invalid:Variant in [{"kind":"shard","dog":"unknown"}, {"kind":"treat","dog":"xu"},
				{"kind":"stone","dog":"muc"},{"kind":false,"dog":"muc"},{"kind":"random","dog":""}]:
		reject(p,invalid,"malformed, random, foreign and unowned rejected")
	for key:String in ["cost","gain","received","currency"]:
		var wrong:=offer.duplicate()
		wrong[key]=-999
		reject(p,wrong,"tampered quote")
	var shards:=int(p.state.shards.get("muc",0))
	ck(p.exchange_reward(offer).ok and p.state.coins==70 and int(p.state.shards.muc)==shards+1,"exactly chosen owned recipient")
	reject(p,offer,"repeated stale request")
	p.state.dogs.muc.star=5
	ck(not p.exchange_quote("shard","muc").ok and not p.exchange_quote("treat","muc").ok,"max star dog denied")
	p.state.dogs.muc.star=4;p.state.shards.muc=40
	ck(not p.exchange_quote("treat","muc").ok,"already has enough final shards")
	p.state.stone=Player.CAP-4
	ck(not p.exchange_quote("stone").ok,"atomic receiver cap; no wasted Xu")
	p.state.coins=9;p.state.treats=0
	ck(not p.exchange_quote("shard","vang").ok and not p.exchange_quote("stone").ok and not p.exchange_quote("treat","vang").ok,"no insufficient balances")
	# Fit exact actual owned-dog star progression with universal treat, not a
	# surrogate star boost. No campaign unlocks or battle counter changes.
	p.state.dogs.muc.star=1;p.state.shards.muc=9;p.state.treats=1
	offer=p.exchange_quote("treat","muc")
	ck(p.exchange_reward(offer).ok and p.state.treats==0 and p.state.shards.muc==10,"treat chosen recipient")
	ck(p.star_up("muc").ok and p.state.dogs.muc.star==2 and int(p.state.shards.get("muc",0))==0,"native star upgrade uses converted shard")
	# Test two real entrances and atomic persistence with v4 existing fields.
	await mount()
	for n:int in range(1,31):app.player.claim_stage(n)
	p=app.player
	p.state.played=2;p.state.last_played=DAY;p.state.coins=65;p.state.treats=3
	p.state.weekly_last_paid=7;p.state.tower_cleared=5;p.state.sound=false
	p.state.shards.muc=2
	p.state.dogs.muc.star=1
	for id:String in p.unseen_stories():p.see("story:"+id)
	app.save_now()
	app.go("tower");await frames()
	var links:Array[Node]=app.screen.find_children("*","Button",true,false)
	var tower_shop:Button
	for b:Button in links:
		if b.text=="Đổi quà": tower_shop=b
	await press(tower_shop)
	ck(app.screen_name=="shop","tower entry")
	for vp:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		root.size=vp;await frames()
		var panel:Control=app.screen
		for b:Control in [panel.dog_picker,panel.shard_button,panel.stone_button,panel.treat_button]:
			ck(b.size.y>=50 and b.get_global_rect().end.x<=panel.get_global_rect().end.x+1,"native control fits width with tap target")
		var found:=false
		for i:int in panel.dog_picker.item_count:
			if panel.dog_picker.get_item_metadata(i)=="muc":
				panel.dog_picker.select(i);panel.dog_picker.item_selected.emit(i);found=true
		ck(found and panel.selected=="muc","owned dog chooser")
	# Exactly one payment even when old screen emits twice before next frame.
	var old:Control=app.screen
	var old_quote:Dictionary=old._offers.shard.duplicate(true)
	old.shard_button.pressed.emit()
	if is_instance_valid(old): old.exchange_requested.emit(old_quote)
	await frames()
	ck(p.state.coins==55 and p.state.shards.muc==3,"one purchase per current quote")
	await press(app.screen.stone_button)
	ck(p.state.coins==35,"stone price debited")
	var wallet:=p.state.duplicate(true)
	app.store.blocked_file=SaveStore.MAIN
	await press(app.screen.treat_button)
	ck(app.unsaved!="" and p.state.treats==2 and p.state.shards.muc==4,"failed disk write keeps atomic in-memory debit+credit")
	ck(app.screen.treat_button.disabled and app.screen.shard_button.disabled and app.screen.stone_button.disabled,"can't stack purchases while unsaved")
	var held:=p.state.duplicate(true)
	app.store.blocked_file=""
	app.retry_save();await frames()
	ck(app.unsaved=="","retry saves entire purchase once")
	await mount()
	p=app.player
	ck(p.state==held and p.state.coins==35 and p.state.stone==wallet.stone,"all currency, progress, challenges and daily state preserved through reopen")
	app.go("home");await frames()
	await press(app.screen.chest_button)
	var daily_shop:Button
	for b:Button in app.screen.find_children("*","Button",true,false):
		if b.text=="Đổi quà":daily_shop=b
	await press(daily_shop)
	ck(app.screen_name=="shop","day2 coin route accessible outside Tower")
	await press(app.screen.back_button)
	ck(app.screen_name=="daily","back to originating panel")
	app.free()
	print("PASS" if failures==0 else "FAIL"," deterministic native reward exchange: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
