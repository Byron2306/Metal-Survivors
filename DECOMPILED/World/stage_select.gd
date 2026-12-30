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

const STOPS=["level2","world","level3","level5","level4","level6","level7","level8","level9","level10","level11","level12","hall"]
const ACTS=["Black","Death","Thrash","Power","Doom","Glam","Folk","Progressive","Industrial","Nu","Viking","Punk","Symphonic"]
const TINT=["bdefff","ff8355","ffc377","ffe798","a3ea90","ff8bdc","ffc774","d8acf9","ccff74","ffa483","86faf4","ff726c","ffce85"]
var maps={}
var picks=[]
var map_art=TextureRect.new()
var venue_name=Label.new()
var subtitle=Label.new()
var choosing=false
var selected=-1

func caption(item,x,y,w,h,pt,col):
    item.position=Vector2(x,y)
    item.size=Vector2(w,h)
    item.add_theme_font_size_override("font_size",pt)
    item.add_theme_color_override("font_color",Color(col))
    item.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(item)
    return item

func _ready():
    for child in get_children():
        if child is CanvasItem:child.hide()
    var bg=ColorRect.new()
    bg.color=Color("0b0911")
    bg.size=Vector2(640,360)
    add_child(bg)
    caption(Label.new(),16,9,210,30,19,"ffe2ad").text="STAGE SELECT"
    caption(Label.new(),16,41,209,18,10,"c1aead").text="FREE PLAY     /     WORLD TOUR"
    map_art.position=Vector2(224,39)
    map_art.size=Vector2(400,225)
    map_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    map_art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    add_child(map_art)
    caption(venue_name,224,276,400,30,20,"ffca77")
    caption(subtitle,225,311,400,20,11,"e0d6da")
    var first=12 if Global.career.Progress.key(Global.selected_character)=="seraphina" else 0
    for i in 14:
        var b=Button.new()
        b.position=Vector2(16+99*(i%2),68+39*floori(i/2.0))
        b.size=Vector2(94,33)
        b.text=ACTS[i] if i<13 else "‹   Back"
        b.add_theme_font_size_override("font_size",12)
        b.add_theme_color_override("font_color",Color("fceedd"))
        for state in ["normal","hover","pressed","focus"]:
            var plate=StyleBoxFlat.new()
            plate.bg_color=Color("211c28" if state=="normal" else "7c202d")
            plate.border_color=Color("483845" if state=="normal" else "ffce8b")
            plate.set_border_width_all(1)
            plate.set_corner_radius_all(3)
            b.add_theme_stylebox_override(state,plate)
        add_child(b)
        picks.append(b)
        b.mouse_entered.connect(b.grab_focus)
        if i==13:b.pressed.connect(_on_btn_exit_click_end)
        else:
            b.focus_entered.connect(preview.bind(i))
            b.pressed.connect(choose_stop.bind(i))
    for i in 14:
        var b=picks[i]
        b.focus_neighbor_left=b.get_path_to(picks[i^1])
        b.focus_neighbor_right=b.focus_neighbor_left
        b.focus_neighbor_top=b.get_path_to(picks[posmod(i-2,14)])
        b.focus_neighbor_bottom=b.get_path_to(picks[(i+2)%14])
    picks[first].grab_focus()
    preview(first)

func preview(i):
    if selected==i:return
    selected=i
    var key=STOPS[i]
    if not maps.has(key):
        var im=Image.new()
        if i==12:
            im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://World/vienna.bin"))
        else:
            var n=[1,2,0,3,4,5,6,7,8,9,10,11][i]
            var data=FileAccess.get_file_as_bytes("res://Finale/cinema%d.webp"%(7+floori(n/4.0)))
            if im.load_webp_from_buffer(data)==OK:
                var w=floori(im.get_width()/2.0)
                var h=floori(im.get_height()/2.0)
                im=im.get_region(Rect2i((n%2)*w+2,floori((n%4)/2.0)*h+2,w-4,h-4))
        if not im.is_empty():
            im.resize(800,450,Image.INTERPOLATE_BILINEAR)
            maps[key]=ImageTexture.create_from_image(im)
        else:maps[key]=load("res://Textures/stage_bg.png")
        if maps.size()>4:maps.erase(maps.keys()[0])
    map_art.texture=maps[key]
    venue_name.text="Requiem Hall" if i==12 else ACTS[i]+(" Rock" if i==11 else " Metal")
    venue_name.add_theme_color_override("font_color",Color(TINT[i]))
    subtitle.text="Symphonic Metal   /   Vienna    •    Free play" if i==12 else ("%02d   /   %s    •    Free play"%[i+1,Global.career.Progress.key(Global.selected_character).capitalize()])

func choose_stop(i):
    if choosing:return
    choosing=true
    if i==12:
        if Global.gig("hall",true)!=OK:choosing=false
    else:
        _load_level_with_screen("res://World/"+STOPS[i]+".tscn",ACTS[i])
        choosing=false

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
