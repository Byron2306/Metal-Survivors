extends SceneTree

func _init():
    var dir = DirAccess.open("res://.godot/imported")
    if dir:
        dir.list_dir_begin()
        var file_name = dir.get_next()
        while file_name != "":
            if file_name.ends_with(".sample"):
                var path = "res://.godot/imported/" + file_name
                var audio = ResourceLoader.load(path)
                if audio is AudioStream:
                    # For WAV export, need to get data
                    # Godot doesn't have direct save, but can use AudioStreamWAV
                    if audio is AudioStreamWAV:
                        var out_path = "res://converted_audio/" + file_name.replace(".sample", ".wav")
                        DirAccess.make_dir_recursive_absolute("res://converted_audio")
                        var file = FileAccess.open(out_path, FileAccess.WRITE)
                        if file:
                            file.store_buffer(audio.data)
                            file.close()
                            print("Converted: " + file_name)
                    elif audio is AudioStreamMP3:
                        var out_path = "res://converted_audio/" + file_name.replace(".sample", ".mp3")
                        DirAccess.make_dir_recursive_absolute("res://converted_audio")
                        var file = FileAccess.open(out_path, FileAccess.WRITE)
                        if file:
                            file.store_buffer(audio.data)
                            file.close()
                            print("Converted: " + file_name)
            file_name = dir.get_next()
    quit()