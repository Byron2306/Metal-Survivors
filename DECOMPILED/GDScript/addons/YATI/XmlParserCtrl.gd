





















@tool
extends RefCounted

var _parser = null
var _parsed_file_name = ""

func _init():
    _parser = XMLParser.new()

func open(tiled_file_content: PackedByteArray, source_file) -> int:
    _parsed_file_name = source_file
    return _parser.open_buffer(tiled_file_content)

func next_element():
    var err = parse_on()
    if err != OK:
        return null
    if _parser.get_node_type() == XMLParser.NODE_TEXT:
        var text = _parser.get_node_data().strip_edges(true, true)
        if text.length() > 0:
            return "<data>"
    while _parser.get_node_type() != XMLParser.NODE_ELEMENT and _parser.get_node_type() != XMLParser.NODE_ELEMENT_END:
        err = parse_on()
        if err != OK:
            return null
    return _parser.get_node_name()

func is_end() -> bool:
    return _parser.get_node_type() == XMLParser.NODE_ELEMENT_END

func is_empty() -> bool:
    return _parser.is_empty()

func get_data() -> String:
    return _parser.get_node_data()

func get_attributes() -> Dictionary:
    var attributes = {}
    for i in range(_parser.get_attribute_count()):
        attributes[_parser.get_attribute_name(i)] = _parser.get_attribute_value(i)
    return attributes

func parse_on() -> int:
    var err = _parser.read()
    if err != OK:
        printerr("Error parsing file '" + _parsed_file_name + "' (around line " + str(_parser.get_current_line()) + ").")
    return err
