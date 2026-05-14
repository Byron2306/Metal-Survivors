extends SceneTree

func _init():
    var dir = DirAccess.open("res://.godot/imported")
    if dir:
        dir.list_dir_begin()
        var file_name = dir.get_next()
        while file_name != "":
            if file_name.ends_with(".ctex"):
                var path = "res://.godot/imported/" + file_name
                var tex = ResourceLoader.load(path)
                if tex is Texture2D:
                    var img = tex.get_image()
                    if img:
                        var out_path = "res://converted_images/" + file_name.replace(".ctex", ".png")
                        DirAccess.make_dir_recursive_absolute("res://converted_images")
                        img.save_png(out_path)
                        print("Converted: " + file_name)
            file_name = dir.get_next()
    quit()