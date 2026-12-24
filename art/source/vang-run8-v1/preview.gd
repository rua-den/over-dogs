extends Node2D
## Controlled art preview, not gameplay. No save, battles or existing game scene touched.
const FRAMES = preload("res://sample.tres")
const COMPASS = ["e","se","s","sw","w","nw","n","ne"]
const TABLE = ["n","ne","e","se","s","sw","w","nw"]
var dog: AnimatedSprite2D
var caption: Label
var frozen := false
var dogs: Array[AnimatedSprite2D] = []

func heading_of(vector: Vector2) -> String:
    return COMPASS[posmod(roundi(vector.angle() / (PI / 4.0)), 8)]

func text_at(words: String, pt: Vector2, size: int = 16) -> Label:
    var label := Label.new()
    label.text = words
    label.position = pt
    label.add_theme_font_size_override("font_size",size)
    add_child(label)
    return label

func sprite_at(dir: String, pt: Vector2, zoom: float) -> AnimatedSprite2D:
    var a := AnimatedSprite2D.new()
    a.sprite_frames = FRAMES
    a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    a.centered = false
    a.offset = Vector2(-64,-119)
    a.position = pt
    a.scale = Vector2.ONE * zoom
    add_child(a)
    a.play("run_"+dir)
    dogs.append(a)
    return a

func _ready() -> void:
    RenderingServer.set_default_clear_color(Color("#1e2b30"))
    text_at("Vàng / Run • private art preview",Vector2(22,10),24)
    text_at("8 headings at 48 px (nearest). Arrows: steer below. Space: pause all. Period: step.",Vector2(22,49))
    for i in TABLE.size():
        var x: float = 54+85*i
        sprite_at(TABLE[i],Vector2(x,150),48./128.)
        text_at(TABLE[i].to_upper(),Vector2(x-10,158))
    dog = sprite_at("se",Vector2(355,315),48./128.)
    caption = text_at("SE • 48 px • 360 ms loop",Vector2(22,380))
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(18,209,700,152),Color("#283f3c"))
    for i in 22:
        draw_line(Vector2(21+i*32,209),Vector2(21+i*32,361),Color("#334b47"))
    for j in 5:
        draw_line(Vector2(18,215+j*32),Vector2(718,215+j*32),Color("#334b47"))

func _process(delta: float) -> void:
    var move := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
    if move.length_squared()>.02 and not frozen:
        var dir := heading_of(move)
        if str(dog.animation)!="run_"+dir: dog.play("run_"+dir)
        dog.position += move * 75.0 * delta
        dog.position = dog.position.clamp(Vector2(41,250),Vector2(690,354))
    caption.text = "%s • frame %02d / 12%s" % [str(dog.animation).to_upper(),dog.frame+1," • paused" if frozen else ""]

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo: return
    if event.keycode==KEY_SPACE:
        frozen = not frozen
        for a in dogs:
            if frozen: a.pause()
            else: a.play()
    elif event.keycode==KEY_PERIOD:
        frozen = true
        for a in dogs:
            a.pause()
            a.frame = (a.frame+1)%12
