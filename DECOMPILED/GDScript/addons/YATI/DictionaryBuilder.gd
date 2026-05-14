





















@tool
extends RefCounted

enum FileType{
    Xml, 
    Json, 
    Unknown
}

func get_dictionary(tiled_file_content: PackedByteArray, source_file: String):
    var type = FileType.Unknown
    var extension = source_file.get_file().get_extension().to_lower()
    if ["tmx", "tsx", "xml", "tx"].find(extension) >= 0:
        type = FileType.Xml
    elif ["tmj", "tsj", "json", "tj", "tiled-project"].find(extension) >= 0:
        type = FileType.Json
    else:
        var chunk = tiled_file_content.slice(0, 11).get_string_from_utf8()
        if chunk.starts_with("<?xml "):
            type = FileType.Xml
        elif chunk.starts_with("{ \""):
            type = FileType.Json

    match type:
        FileType.Xml:
            var dict_builder = preload("DictionaryFromXml.gd").new()
            return dict_builder.create(tiled_file_content, source_file)
        FileType.Json:
            var json = JSON.new()
            if json.parse(tiled_file_content.get_string_from_utf8()) == OK:
                return json.data
        FileType.Unknown:
            printerr("ERROR: File '" + source_file + "' has an unknown type. -> Continuing but result may be unusable")

    return null
