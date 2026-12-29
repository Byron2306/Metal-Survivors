extends Control

const STAGE_SELECT_SCENE: = "res://World/stage_select.tscn"

var _sfx_player: AudioStreamPlayer

func _ready():
    _sfx_player = AudioStreamPlayer.new()
    add_child(_sfx_player)

    # Controller support: auto-focus the first button
    var axel: = get_node_or_null("GridContainer/btn_axel")
    if not axel:
        # Fallback search if container name differs
        axel = find_child("btn_axel", true, false)
    if axel:
        axel.grab_focus()

func _play_start_and_go(character_path: String) -> void :
    Global.selected_character = character_path
    var stream_path: = Global.get_character_audio(character_path, "start")
    var played: = false
    if stream_path != "":
        var stream = load(stream_path)
        if stream:
            _sfx_player.stream = stream
            _sfx_player.play()
            played = true
    if played:
        await _sfx_player.finished
    if is_instance_valid(self) and is_inside_tree():
        if Global.garage_page in ["photo","tour","albums"]:
            if Global.garage_page=="photo":
                Global.garage_page = ""
            Global.return_home()
        else:
            get_tree().change_scene_to_file(STAGE_SELECT_SCENE)

func _on_btn_axel_click_end():
    _play_start_and_go("res://Textures/Player/axel_sprite.png")

func _on_btn_lucias_click_end():
    _play_start_and_go("res://Textures/Player/lucias_sprite.png")

func _on_btn_brutus_click_end():
    _play_start_and_go("res://Textures/Player/brutus_sprite.png")

func _on_btn_aiden_click_end():
    _play_start_and_go("res://Textures/Player/aiden_sprite.png")

func _on_btn_doug_click_end():
    _play_start_and_go("res://Textures/Player/doug_sprite.png")

func _on_btn_jesse_click_end():
    _play_start_and_go("res://Textures/Player/jesse_sprite.png")

func _on_btn_malcolm_click_end():
    _play_start_and_go("res://Textures/Player/malcolm_sprite.png")

func _on_btn_xavier_click_end():
    _play_start_and_go("res://Textures/Player/xavier_sprite.png")

func _on_btn_stryker_click_end():
    _play_start_and_go("res://Textures/Player/stryker_sprite.png")

func _on_btn_kyle_click_end():
    _play_start_and_go("res://Textures/Player/kyle_sprite.png")

func _on_btn_laurelei_click_end():
    _play_start_and_go("res://Textures/Player/laurelei_sprite.png")

func _on_btn_artie_click_end():
    _play_start_and_go("res://Textures/Player/artie_sprite.png")

func _on_btn_back_click_end():
    if Global.garage_page in ["free_tour","free_albums"]:
        Global.garage_page = Global.garage_page.trim_prefix("free_")
    elif Global.garage_page not in ["tour","albums"]:
        Global.garage_page = ""
    Global.return_home()

func _unhandled_input(event):
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _on_btn_back_click_end()
