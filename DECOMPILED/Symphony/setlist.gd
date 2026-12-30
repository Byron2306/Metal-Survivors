extends RefCounted
static func tracks()->Array:
    var path="res://Symphony/setlist.json"
    if not FileAccess.file_exists(path):return []
    var listing=JSON.parse_string(FileAccess.get_file_as_string(path))
    return listing if listing is Array else []

static func decode(path):
    if not FileAccess.file_exists(path):return null
    var song=AudioStreamMP3.new()
    song.data=FileAccess.get_file_as_bytes(path)
    return song if song.get_length()>0 else null
