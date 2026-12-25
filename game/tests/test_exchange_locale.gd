extends SceneTree
var checks:=0
var fails:=0

func _initialize()->void: run.call_deferred()

func ck(ok:bool, why:String)->void:
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL shop locale: ",why)


func run()->void:
	OdLocale.preference_path="user://shop_locale_%d.cfg"%Time.get_ticks_usec()
	var app:Control=load("res://ui/main.tscn").instantiate()
	app.save_directory="user://shop_locale_save_%d"%Time.get_ticks_usec()
	root.add_child(app)
	await process_frame
	app.player.claim_stage(1);app.player.claim_stage(2)
	app.player.state.played=2
	app.player.state.coins=30
	app.player.state.treats=2
	var before:Dictionary=app.player.state.duplicate(true)
	for lang:String in ["en","vi"]:
		ck(OdLocale.change(lang)==OK,"change presentation locale")
		app.go("shop")
		await process_frame
		await process_frame
		var p:Control=app.screen
		ck(app.screen_name=="shop" and p.selected==app.player.state.focus,"same roster choice")
		var english:=lang=="en"
		ck(p.shard_button.text==("10 coins → 1 pup shard" if english else "10 xu → 1 mảnh cún"),"dynamic shard price")
		ck(p.stone_button.text==("20 coins → 5 forge stones" if english else "20 xu → 5 đá rèn"),"dynamic stone price")
		ck(p.wallet.text.contains("30 coins" if english else "30 xu"),"dynamic wallet")
		ck(p.details.text.contains("Stars" if english else "Sao"),"dynamic star display")
		ck(app.player.state==before,"locale does not mutate or spend")
	app.free()
	print("PASS" if fails==0 else "FAIL"," Exchange localization: ",checks," checks, ",fails," failures")
	quit(0 if fails==0 else 1)
