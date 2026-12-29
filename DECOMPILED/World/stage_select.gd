extends Control

const LOADING_SCREEN = "res://World/loading_screen.tscn"

var level1 = "res://World/level2.tscn"
var level2 = "res://World/world.tscn"
var level3 = "res://World/level3.tscn"
var level4 = "res://World/level5.tscn"
var level5 = "res://World/level4.tscn"
var level6 = "res://World/level6.tscn"
var level7 = "res://World/level7.tscn"
var level8 = "res://World/level8.tscn"
var level9 = "res://World/level9.tscn"
var level10 = "res://World/level10.tscn"
var level11 = "res://World/level11.tscn"
var level12 = "res://World/level12.tscn"

func _ready():
    # Controller support: auto-focus the first button
    var btn1: = get_node_or_null("GridContainer/btn_play1")
    if not btn1:
        btn1 = find_child("btn_play1", true, false)
    if btn1:
        btn1.grab_focus()

func _load_level_with_screen(level_path: String, stage_name: String) -> void:
    if not ResourceLoader.exists(level_path):
        push_error("Level path does not exist: " + level_path)
        return
    Global.free_play = true
    Global.selected_level = level_path
    var error = get_tree().change_scene_to_file(LOADING_SCREEN)
    if error != OK:
        push_error("Failed to load loading screen for " + stage_name + ": " + str(error))
        # Fallback to direct load if loading screen fails
        get_tree().change_scene_to_file(level_path)

func _on_btn_play1_click_end():
    _load_level_with_screen(level1, "Stage 1: Black Metal")

func _on_btn_play2_click_end():
    _load_level_with_screen(level2, "Stage 2: Death Metal")

func _on_btn_play3_click_end():
    _load_level_with_screen(level3, "Stage 3: Thrash Metal")

func _on_btn_play4_click_end():
    _load_level_with_screen(level4, "Stage 4: Power Metal")

func _on_btn_play5_click_end():
    _load_level_with_screen(level5, "Stage 5: Doom Metal")

func _on_btn_play6_click_end():
    _load_level_with_screen(level6, "Stage 6: Glam Metal")

func _on_btn_play7_click_end():
    _load_level_with_screen(level7, "Stage 7: Folk Metal")

func _on_btn_play8_click_end():
    _load_level_with_screen(level8, "Stage 8: Prog Metal")

func _on_btn_play9_click_end() -> void:
    _load_level_with_screen(level9, "Stage 9: Industrial Metal")

func _on_btn_exit_click_end():
    Global.garage_page = Global.garage_page.trim_prefix("free_") if Global.garage_page in ["free_tour","free_albums"] else ""
    Global.return_home()

func _unhandled_input(event):
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _on_btn_exit_click_end()

func _on_btn_play_10_click_end() -> void:
    _load_level_with_screen(level10, "Stage 10: Nu Metal")

func _on_btn_play_11_click_end() -> void:
    _load_level_with_screen(level11, "Stage 11: Viking Metal")

func _on_btn_play_12_click_end() -> void:
    _load_level_with_screen(level12, "Stage 12: Punk Rock")
