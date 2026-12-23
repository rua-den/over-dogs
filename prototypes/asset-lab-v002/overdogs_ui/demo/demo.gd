extends Control
## Skin sample only. No saves, resource rewards or battle logic.
const SKIN := preload("res://overdogs_ui/od-ui_v001.tres")
const TEX := "res://overdogs_ui/textures/od-icon-%s_v001.png"
var page := 0
var picked := 1
var selected_rate := 1
var paused := false
var rootbox: VBoxContainer
var shell: MarginContainer
var gallery_mode: bool
var ink := Color("#264438")
var cream := Color("#fff0ce")
func _ready() -> void:
 theme = SKIN
 gallery_mode = name == "Gallery"
 redraw()
func row(parent: Control, gap := 5) -> HBoxContainer:
 var r := HBoxContainer.new()
 r.add_theme_constant_override("separation",gap)
 parent.add_child(r)
 return r
func stack(parent: Control, gap := 3) -> VBoxContainer:
 var v := VBoxContainer.new()
 v.add_theme_constant_override("separation",gap)
 parent.add_child(v)
 return v
func box(parent: Control, v: String) -> PanelContainer:
 var p := PanelContainer.new()
 p.theme_type_variation = StringName(v)
 parent.add_child(p)
 return p
func label(parent: Control, message: String, size_px: int, color: Color, wrapping := false) -> Label:
 var l := Label.new()
 l.text = message
 l.add_theme_color_override("font_color",color)
 l.add_theme_font_size_override("font_size",size_px)
 if wrapping: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 parent.add_child(l)
 return l
func btn(parent: Control, message: String, v: String, glyph := "", squeezed := false) -> Button:
 var b := Button.new()
 b.text = message
 b.theme_type_variation = StringName(v)
 b.custom_minimum_size = Vector2(44,44)
 b.add_theme_font_size_override("font_size",12 if squeezed else 14)
 b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 if glyph != "":
  b.icon = load(TEX % glyph)
  b.add_theme_constant_override("icon_max_width",18)
 parent.add_child(b)
 return b
func goto(p: int) -> void:
 page = p
 redraw()
func redraw() -> void:
 if is_instance_valid(shell):
  remove_child(shell)
  shell.queue_free()
 shell = MarginContainer.new()
 add_child(shell)
 shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for side in ["left","right","top","bottom"]:
  shell.add_theme_constant_override("margin_"+side,8)
 rootbox=stack(shell,5)
 if gallery_mode:
  gallery()
  return
 var top := row(rootbox)
 var brand := box(top,"ODBrand")
 brand.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 label(brand,"OVERDOGS   /   SỔ SÂN",15,cream)
 btn(top,"6","ODResource","rice").pressed.connect(goto.bind(0))
 btn(top,"","ODRound","settings").pressed.connect(goto.bind(1))
 var pagebox:=box(rootbox,"ODBook" if page != 2 else "ODSlab")
 pagebox.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var content:=stack(pagebox,5)
 if page==0:
  label(content,"SỔ CÁ THỂ     /     01",11,Color("#6e603c"))
  label(content,"Hồ sơ Vàng",23,ink)
  label(content,"Cún ngoài sân · Chó cỏ Việt",13,ink)
  var ticket:=box(content,"ODTicket")
  label(ticket,"Độ no của cún",13,ink)
  var bar:=ProgressBar.new()
  bar.value=62
  bar.show_percentage=false
  bar.custom_minimum_size=Vector2(0,8)
  bar.theme_type_variation=&"ODHunger"
  content.add_child(bar)
  label(content,"62 / 100",12,ink)
  var spacer:=Control.new()
  spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
  content.add_child(spacer)
  var slab:=box(content,"ODSlab")
  var sub:=stack(slab)
  label(sub,"CHĂM SÓC  /  01",10,Color("#efca82"))
  label(sub,"Bát cơm đầu tiên",18,cream)
  label(sub,"Không đủ thức ăn? Hãy ghé bản đồ để kiếm thêm.",12,cream,true)
  var r:=row(sub)
  btn(r,"Cho ăn","ODPrimary","rice").pressed.connect(goto.bind(2))
  btn(r,"Để sau","ODSand").pressed.connect(goto.bind(1))
 elif page==1:
  label(content,"SỔ ĐÀN    /    02",11,Color("#6e603c"))
  label(content,"Chuồng cún",23,ink)
  var rr:=row(content)
  var search:=LineEdit.new()
  search.placeholder_text="Tìm cún…"
  search.theme_type_variation=&"ODField"
  search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  search.custom_minimum_size=Vector2(60,44)
  rr.add_child(search)
  var filter:=OptionButton.new()
  filter.theme_type_variation=&"ODSelect"
  for t in ["Tất cả","Ngoài sân","Trong chuồng"]: filter.add_item(t)
  filter.get_popup().theme_type_variation=&"ODPopup"
  filter.custom_minimum_size=Vector2(95,44)
  rr.add_child(filter)
  var grid:=GridContainer.new()
  grid.columns=5
  content.add_child(grid)
  for i in 15:
   if i<7:
    var cell:=btn(grid,["Vàng","Na","Milo","Mây","Gạo","Mực","Bông"][i],"ODCrateSelected" if i==picked else "ODCrate","",true)
    cell.pressed.connect(pick.bind(i))
   else:
    var empty:=box(grid,"ODEmptyCrate")
    empty.custom_minimum_size=Vector2(44,44)
    empty.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  label(content,"Dấu góc + viền = đang chọn",12,ink)
 else:
  label(content,"SÂN PHƠI    /    03",11,Color("#efca82"))
  label(content,"Điều khiển trận",22,cream)
  var rates:=row(content)
  for k in [1,2,4]:
   btn(rates,"×%d"%k,"ODBattleSelected" if k==selected_rate else "ODBattle").pressed.connect(speed.bind(k))
  btn(content,"Tiếp tục" if paused else "Tạm dừng","ODPrimary" if paused else "ODBattle","play" if paused else "pause").pressed.connect(pause_demo)
  var confirm:=box(content,"ODConfirm")
  var cs:=stack(confirm)
  label(cs,"Rời sân phơi?",17,cream)
  label(cs,"Giữ đội hình, không mất thức ăn.",12,cream,true)
  var actions:=row(cs)
  btn(actions,"Ở lại","ODUtility").pressed.connect(goto.bind(2))
  btn(actions,"Về bản đồ","ODPrimary").pressed.connect(goto.bind(0))
 var dock:=box(rootbox,"ODDock")
 var nav:=row(dock,3)
 for i in 3:
  btn(nav,["Nhà","Chuồng","Trận"][i],"ODTabSelected" if i==page else "ODTab","",true).pressed.connect(goto.bind(i))
func pick(i: int) -> void:
 picked=i
 redraw()
func speed(i: int) -> void:
 selected_rate=i
 redraw()
func pause_demo() -> void:
 paused=not paused
 redraw()
func gallery() -> void:
 var scroll:=ScrollContainer.new()
 rootbox.add_child(scroll)
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var rows:=stack(scroll,7)
 rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 label(rows,"OVERDOGS   /   UI GALLERY",18,cream)
 for v in ["ODPrimary","ODSand","ODUtility","ODResource","ODRound","ODBack","ODTab","ODMapPin","ODCrate","ODPortrait","ODBattle","ODCell","ODHotspot"]:
  var r:=row(rows)
  var n:=label(r,v,12,cream)
  n.custom_minimum_size.x=95
  btn(r,"Thường",v,"",true)
  var d:=btn(r,"Khóa",v,"",true)
  d.disabled=true
