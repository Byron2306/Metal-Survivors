extends Control

const STAGE_SELECT_SCENE: = "res://World/stage_select.tscn"

var _sfx_player: AudioStreamPlayer

const Album=preload("res://Symphony/portraits.gd")
var choosing=false
var cover=TextureRect.new()
var heading=Label.new()
var genre=Label.new()
var tiles=[]
var current_artist=-1
var wanted=-1
var delay=0.0

func lettering(item,x,y,w,h,pt,ink):
    item.position=Vector2(x,y)
    item.size=Vector2(w,h)
    item.mouse_filter=Control.MOUSE_FILTER_IGNORE
    item.add_theme_font_size_override("font_size",pt)
    item.add_theme_color_override("font_color",Color(ink))
    add_child(item)
    return item

func tile(x,y,w,title):
    var b=Button.new()
    b.text=title
    b.position=Vector2(x,y)
    b.size=Vector2(w,26)
    b.add_theme_font_size_override("font_size",12)
    b.add_theme_color_override("font_color",Color("e1d9da"))
    for state in ["normal","hover","pressed","focus"]:
        var panel=StyleBoxFlat.new()
        panel.bg_color=Color("201d29e7" if state=="normal" else "882e30")
        panel.border_color=Color("54434c" if state=="normal" else "ffc875")
        panel.set_border_width_all(1)
        panel.set_corner_radius_all(3)
        b.add_theme_stylebox_override(state,panel)
    add_child(b)
    return b

func _ready():
    for child in get_children():
        if child is CanvasItem:child.hide()
    _sfx_player=AudioStreamPlayer.new()
    add_child(_sfx_player)
    cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    cover.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
    cover.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    cover.size=Vector2(640,360)
    add_child(cover)
    var shade=TextureRect.new()
    var ramp=GradientTexture2D.new()
    ramp.gradient=Gradient.new()
    ramp.gradient.offsets=PackedFloat32Array([0,0.32,0.62,1])
    ramp.gradient.colors=PackedColorArray([Color("080810ff"),Color("0e0a14ec"),Color("0a081200"),Color("0a081200")])
    shade.texture=ramp
    shade.size=cover.size
    add_child(shade)
    lettering(genre,20,14,297,17,10,"ffce85")
    lettering(heading,19,29,292,40,27,"fff4dd")
    var first=0
    for i in Album.ACTS.size():
        var id=Album.ACTS[i]
        var b=tile(20+117*(i%2),79+31*floori(i/2.0),112,id.capitalize())
        b.name=id.capitalize()
        b.focus_entered.connect(preview.bind(i))
        b.mouse_entered.connect(b.grab_focus)
        b.pressed.connect(pick.bind(id))
        tiles.append(b)
        if Global.career.Progress.key(Global.selected_character)==id:first=i
    var back=tile(137,265,112,"‹   Back")
    back.pressed.connect(_on_btn_back_click_end)
    back.mouse_entered.connect(back.grab_focus)
    tiles.append(back)
    for i in tiles.size():
        var b=tiles[i]
        b.focus_neighbor_top=b.get_path_to(tiles[posmod(i-2,tiles.size())])
        b.focus_neighbor_bottom=b.get_path_to(tiles[(i+2)%tiles.size()])
        b.focus_neighbor_left=b.get_path_to(tiles[i^1])
        b.focus_neighbor_right=b.focus_neighbor_left
    lettering(Label.new(),20,311,280,20,10,"d5c6b4").text="SELECT PERFORMER     /     ENTER  ·  A"
    tiles[first].grab_focus()
    preview(first)
    _process(1.0)

func preview(index):
    wanted=index
    delay=0.06

func _process(dt):
    if current_artist==wanted or wanted<0:return
    delay-=dt
    if delay>0:return
    current_artist=wanted
    var id=Album.ACTS[wanted]
    heading.text=id.capitalize()
    genre.text="%02d   /   %02d      •      %s METAL"%[wanted+1,Album.ACTS.size(),Album.GENRE[wanted]]
    genre.add_theme_color_override("font_color",Color(Album.TINT[wanted]))
    var image=Image.new()
    if image.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://Symphony/"+id+".bin"))==OK:
        cover.texture=ImageTexture.create_from_image(image)
    else:cover.texture=null

func pick(id):
    if choosing:return
    choosing=true
    for b in tiles:b.disabled=true
    _play_start_and_go("res://Textures/Player/"+id+"_sprite.png")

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
    if not choosing and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _on_btn_back_click_end()
