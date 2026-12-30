extends Control

var player_select = "res://World/player_select.tscn"
var upgrade_scene = "res://TitleScreen/meta_progression.tscn"

var title_top
var title_bottom
var fire_bg
var btn_play
var btn_upgrade
var btn_exit
var music_player
var slam_sfx

func _ready():
    Global.title_return()
    var card = preload("res://Career/pass.gd").new()
    card.title = true
    add_child(card)
    if OS.is_debug_build():
        add_child(preload("res://Scripts/debug_gold.gd").new())
    title_top = $TitleContainer/TitleTop
    title_bottom = $TitleContainer/TitleBottom
    fire_bg = $TitleContainer/FireBG
    btn_play = get_node_or_null("btn_play")
    btn_upgrade = get_node_or_null("btn_upgrade")
    btn_exit = get_node_or_null("btn_exit")
    music_player = $AudioStreamPlayer
    slam_sfx = $SlamSFX
    slam_sfx.max_polyphony = 3
    slam_sfx.volume_db = -1.5
    music_player.volume_db = -5.0
    if not music_player.finished.is_connected(_restart_title_music):
        music_player.finished.connect(_restart_title_music)

    if btn_play:
        btn_play.hide()
    if btn_upgrade:
        btn_upgrade.hide()
    if btn_exit:
        btn_exit.hide()
    if fire_bg:
        fire_bg.visible = false
    music_player.autoplay = false

    if title_top == null or title_bottom == null:
        return

    var top_target    = title_top.position
    var bottom_target = title_bottom.position

    # METAL  — slams down from top
    title_top.position    = Vector2(top_target.x,    -title_top.size.y    * 2.0)
    # SURVIVORS — slams down from top (as requested)
    title_bottom.position = Vector2(bottom_target.x, -title_bottom.size.y * 3.5)

    if fire_bg:
        fire_bg.visible = true
        fire_bg.modulate.a = 0.0

    var intro_tween = create_tween()
    
    # --- Atmosphere: Fire fades in throughout the intro ---
    if fire_bg:
        create_tween().tween_property(fire_bg, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_LINEAR)

    # --- Beat 1: METAL slams in ---
    intro_tween.tween_property(title_top,    "position:y", top_target.y,    0.45) \
        .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    intro_tween.tween_callback(Callable(self, "_play_slam"))
    
    # --- Gap between slams ---
    intro_tween.tween_interval(0.15)
    
    # --- Beat 2: SURVIVORS slams in ---
    intro_tween.tween_property(title_bottom, "position:y", bottom_target.y, 0.45) \
        .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    intro_tween.tween_callback(Callable(self, "_play_slam"))
    
    # --- Finalize ---
    intro_tween.tween_interval(0.32)
    intro_tween.tween_callback(Callable(self, "_on_intro_ready"))

func _play_slam():
    if slam_sfx:
        slam_sfx.play()

func _on_title_intro_complete():
    # Deprecated: replaced by parallel fire fade in _ready
    pass

func _on_intro_ready():
    add_child(preload("res://Symphony/poster.gd").new())
    if btn_play:
        btn_play.show()
        # Give focus to Play so d-pad/A works immediately on controller
        call_deferred("_focus_play_quietly")
    if btn_upgrade:
        btn_upgrade.show()
    if btn_exit:
        btn_exit.show()
    if music_player:
        music_player.play()
    # Wire vertical focus chain: Play → Upgrades → Exit → Play
    if btn_play and btn_upgrade and btn_exit:
        btn_play.focus_neighbor_bottom    = btn_upgrade.get_path()
        btn_upgrade.focus_neighbor_top    = btn_play.get_path()
        btn_upgrade.focus_neighbor_bottom = btn_exit.get_path()
        btn_exit.focus_neighbor_top       = btn_upgrade.get_path()
        btn_exit.focus_neighbor_bottom    = btn_play.get_path()
        btn_play.focus_neighbor_top       = btn_exit.get_path()

func _on_btn_play_click_end():
    if music_player:
        Global.garage_music = music_player.stream
        Global.garage_position = music_player.get_playback_position()
    Global.garage_page = ""
    Global.garage_focus = 0
    if get_tree().change_scene_to_file(Global.GARAGE)!=OK:
        Global.free_play = true
        get_tree().change_scene_to_file(player_select)

func _on_btn_upgrade_click_end():
    Global.garage_page = ""
    get_tree().change_scene_to_file(upgrade_scene)

func _on_btn_exit_click_end():
    get_tree().quit()

func _focus_play_quietly():
    var hover = btn_play.get_node_or_null("snd_hover")
    btn_play.grab_focus()
    if hover:
        hover.stop()

func _restart_title_music() -> void:
    if is_inside_tree():
        music_player.play()
