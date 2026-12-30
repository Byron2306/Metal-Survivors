extends CanvasLayer
const Art=preload("res://Symphony/art.gd")
var card=Control.new()
var age=0.0
var cover=TextureRect.new()
var launching=false

func _ready():
    layer=108
    add_child(card)
    card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cover.texture=Art.sheet("cover")
    cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    cover.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
    cover.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    card.add_child(cover)
    cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var veil=GradientTexture2D.new()
    veil.gradient=Gradient.new()
    veil.gradient.colors=PackedColorArray([Color("070613fa"),Color("0c0716d8"),Color("0c071600")])
    veil.gradient.offsets=PackedFloat32Array([0,0.33,0.72])
    var v=TextureRect.new()
    v.texture=veil
    card.add_child(v)
    v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    line("M E T A L   S U R V I V O R S      /      XIII",29,10,"d9b373")
    line("REQUIEM",53,41,"fff4cf")
    line("HALL",94,41,"f2bc62")
    line("SERAPHINA     /     SYMPHONIC METAL",154,11,"f6c981")
    line("He kept the orchestra playing for a century.\nTonight, she gives them their last note.",181,12,"fff1e0")
    line("Siren’s Aria grows at levels 6, 12 and 18.\nMax Tome and open a boss chest for Dies Irae.",228,10,"efcbaf")
    var btn=Button.new()
    btn.text="RAISE THE CURTAIN    [ENTER]"
    btn.position=Vector2(30,273)
    btn.size=Vector2(211,32)
    btn.add_theme_font_size_override("font_size",11)
    btn.add_theme_color_override("font_color",Color("fff1c5"))
    for state in ["normal","hover","pressed"]:
        var style=StyleBoxFlat.new()
        style.bg_color=Color("701735" if state=="normal" else "ab2641")
        style.border_color=Color("f1ba63")
        style.set_border_width_all(1)
        btn.add_theme_stylebox_override(state,style)
    card.add_child(btn)
    btn.pressed.connect(launch)
    line("[ESC]  BACK     /     GUEST SHOW     /     NO TOUR PROGRESS",320,8,"dbbc9a")
    card.visible=false
    var ticket=Button.new()
    ticket.text="  [F8]   REQUIEM HALL   "
    ticket.position=Vector2(7,32)
    ticket.hide()
    ticket.size=Vector2(137,21)
    ticket.focus_mode=Control.FOCUS_NONE
    ticket.add_theme_font_size_override("font_size",10)
    ticket.add_theme_color_override("font_color",Color("ffe09c"))
    ticket.pressed.connect(toggle)
    ticket.name="Ticket"
    add_child(ticket)

func line(msg,y,size,col):
    var l=Label.new()
    var font=SystemFont.new()
    font.font_names=PackedStringArray(["DejaVu Serif","Georgia"] if size>20 else ["DejaVu Sans","Arial"])
    font.font_weight=700 if size>20 else 500
    l.add_theme_font_override("font",font)
    l.add_theme_font_size_override("font_size",size)
    l.modulate=Color(col)
    l.text=msg
    l.position=Vector2(30,y)
    card.add_child(l)

func toggle():
    card.visible=not card.visible
    $Ticket.visible=not card.visible and get_tree().get_meta("title_hints",false)
    if card.visible:
        var focus=get_viewport().gui_get_focus_owner()
        if focus: focus.release_focus()
    elif get_parent().get_node_or_null("btn_play"): get_parent().get_node("btn_play").grab_focus()

func _process(dt):
    $Ticket.visible=not card.visible and get_tree().get_meta("title_hints",false)
    if card.visible:
        age+=dt
        cover.scale=Vector2.ONE*(1.012+0.012*sin(age*0.33))

func _input(e):
    if not e is InputEventKey or not e.pressed or e.echo: return
    if e.keycode==KEY_F8 or (card.visible and e.keycode==KEY_ESCAPE):
        toggle()
    elif card.visible and e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
        launch()
    elif not card.visible: return
    get_viewport().set_input_as_handled()

func launch():
    if launching: return
    launching=true
    get_tree().set_meta("requiem_entry",true)
    var error=get_tree().change_scene_to_file("res://World/loading_screen.tscn")
    if error!=OK:
        get_tree().remove_meta("requiem_entry")
        launching=false
        push_error("Could not open Requiem Hall")
