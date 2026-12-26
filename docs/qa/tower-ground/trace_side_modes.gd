extends SceneTree
## Same-input full engine trace for both the pinned base and final candidate.
## Pure simulation, no Player/SaveStore, no outcome force.
const TEAM:=["vang","muc","bap","lap","milo"]
const FORM:Array[int]=[17,16,27,19,18]

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path():
		quit(2);return
	var units:Array[Dictionary]=[]
	for id:String in TEAM:
		units.append(Progression.build_unit(id,{"level":20,"star":2,"gear":{}},{},TEAM))
	var rows:Array=[]
	for n:int in range(1,31):
		var st:=Challenges.tower_stage(20,n-1,n)
		var b:=DogBattle.create(st,FORM,units,int(st.foe_pm))
		if b==null:
			quit(1);return
		b.run()
		rows.append({"id":st.id,"encounter":st,"formation":FORM,"squad":units,"events":b.events,"result":b.result(),"receipt":Challenges.tower_receipt(20,n-1,b)})
	for w:int in range(3):
		var st:=Challenges.weekly_stage(30,w)
		var squad:=Challenges.weekly_squad(TEAM)
		var b:=DogBattle.create(st,FORM,squad,int(st.foe_pm))
		if b==null:
			quit(1);return
		b.run()
		rows.append({"id":st.id,"encounter":st,"formation":FORM,"squad":squad,"events":b.events,"result":b.result(),"receipt":Challenges.weekly_receipt(30,w-1,w,b)})
	var f:=FileAccess.open(args[0],FileAccess.WRITE)
	if f==null:
		quit(1);return
	var payload:=JSON.stringify(rows)
	f.store_string(payload+"\n");f.close()
	print("PASS side-mode exact trace: %d bouts, digest "%rows.size(),payload.sha256_text())
	quit(0 if rows.size()==33 else 1)
