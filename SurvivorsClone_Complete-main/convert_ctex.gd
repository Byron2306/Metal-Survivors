extends SceneTree

func _init():
    DirAccess.make_dir_recursive_absolute("res://converted_images")
    var dir = DirAccess.open("res://.godot/imported")
    var converted = 0
    var failed = 0
    if dir:
        dir.list_dir_begin()
        var file_name = dir.get_next()
        while file_name != "":
            if file_name.ends_with(".ctex"):
                var path = "res://.godot/imported/" + file_name
                var tex = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
                if tex and tex is Texture2D:
                    var img = tex.get_image()
                    if img:
                        var out_path = "res://converted_images/" + file_name.replace(".ctex", ".png")
                        img.save_png(out_path)
                        print("OK: " + file_name)
                        converted += 1
                    else:
                        print("SKIP (no image): " + file_name)
                        failed += 1
                else:
                    print("SKIP (load failed): " + file_name)
                    failed += 1
            file_name = dir.get_next()
    print("Done! Converted: " + str(converted) + ", Failed: " + str(failed))
    quit()