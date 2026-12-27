extends SceneTree
## Run externally with --main-pack to test the actual exported Godot resources.
var count := 0
func _initialize() -> void:
    walk("res://")
    print("COUNT ", count)
    quit(0 if count > 250 else 1)

func walk(path: String) -> void:
    for name in ResourceLoader.list_directory(path):
        if name.begins_with("."): continue
        var full := path.path_join(name)
        if name.ends_with("/"):
            walk(full)
        elif name.get_extension() in ["webp", "svg", "png"]:
            var tex := load(full) as Texture2D
            if tex == null:
                push_error(full)
                continue
            var img := tex.get_image()
            if img == null:
                push_error(full)
                continue
            var ctx := HashingContext.new()
            ctx.start(HashingContext.HASH_SHA256)
            ctx.update(img.get_data()) # entire native chain incl all mip levels, alpha and hidden RGB
            print("TEX ", full, " ", img.get_size(), " ", img.get_format(), " ", img.get_mipmap_count(), " ", ctx.finish().hex_encode())
            count += 1
