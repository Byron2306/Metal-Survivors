





















@tool
extends EditorImportPlugin


func _get_importer_name() -> String:
    return "YATI (disabled)"

func _get_visible_name() -> String:
    return "Import from Tiled (disabled)"

func _get_recognized_extensions() -> PackedStringArray:
    return PackedStringArray()

func _get_resource_type() -> String:
    return ""

func _get_save_extension() -> String:
    return ""

func _get_priority() -> float:
    return 0.0

func _get_preset_count() -> int:
    return 0

func _get_preset_name(_preset_index: int) -> String:
    return ""

func _get_import_options(_path: String, _preset_index: int) -> Array:
    return []

func _get_import_order() -> int:
    return 99

func _get_option_visibility(_path: String, _option_name: StringName, _options: Dictionary) -> bool:
    return false

func _import(_source_file: String, _save_path: String, _options: Dictionary, _platform_variants: Array, _gen_files: Array):
    return ERR_SKIP
