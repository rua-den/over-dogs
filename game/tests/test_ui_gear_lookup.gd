extends SceneTree
## Kiểm từng danh tính + món đúng với file Idle, không suy từ vòng đỏ.
const DogView := preload("res://ui/screens/dog_view.gd")

func _initialize() -> void:
	var checks := 0
	var failures := 0
	var fitted := 0
	for d: Dictionary in GameData.dogs():
		for item: Dictionary in GameData.gear().items:
			var expected := ResourceLoader.exists("res://assets/gear/%s/%s.png" % [d.art,item.id])
			var view: Control = DogView.make(d.art,74,{item.slot: {"item":item.id,"tier":1}})
			checks += 2
			if DogView.has_item_art(d.art,item.id) != expected:
				failures += 1
			if view.layer_count() != int(expected):
				failures += 1
			fitted += int(expected)
			view.free()
	checks += 2
	if DogView.has_item_art("vang-battle","__not_an_item__"):
		failures += 1
	if DogView.has_item_art("__not_a_dog__","red-collar"):
		failures += 1
	print("%s gear lookup: %d checks, %d matching files; %d failures" % ["PASS" if failures==0 else "FAIL",checks,fitted,failures])
	quit(int(failures>0))
