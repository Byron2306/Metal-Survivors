extends "res://World/loading_screen.gd"

const ACTS=["axel","lucias","brutus","aiden","doug","jesse","malcolm","xavier","stryker","kyle","laurelei","artie","seraphina"]
const ALIASES={"jessie":"jesse","lucius":"lucias","laurelie":"laurelei","lorelei":"laurelei","stryker":"stryker","striker":"stryker"}
const GENRE=["THRASH","BLACK","DEATH","POWER","DOOM","GLAM","FOLK","PROGRESSIVE","INDUSTRIAL","NU","VIKING","PUNK","SYMPHONIC"]
const TINT=["ffc377","bdefff","ff8355","ffe798","a3ea90","ff8bdc","ffc774","d8acf9","ccff74","ffa483","86faf4","ff726c","ffce85"]
const Setlist=preload("res://Symphony/setlist.gd")
var recital=false
var opener:AudioStreamPlayer
var leaving=false
var picked=""

func _ready()->void:
    recital=get_tree().get_meta("requiem_entry",false)
    var prev=Global.selected_level
    if recital:
        get_tree().remove_meta("requiem_entry")
        Global.selected_level="res://Symphony/hall.tscn"
    if _get_character_name()=="seraphina":
        character_traits["seraphina"]=["[color=#ffdc91]SIREN’S ARIA[/color]","Voices at levels 6, 12, 18","+12% area   +10% duration","−5% max health"]
        character_flavor_text["seraphina"]=["The seats have been empty for a century. Someone is still applauding.","At level 18, bring Tome IV to a boss chest. Let the choir sing.","The Conductor has never allowed an encore to end."]
    var act=_get_character_name()
    if character_flavor_text.has(act) and character_traits.has(act):
        var lines=[]
        for paragraph in character_flavor_text[act]:
            var line=""
            for word in paragraph.split(" "):
                if line.length()+word.length()>83:
                    lines.append(line)
                    line=""
                line=(line+" "+word).strip_edges()
            if line!="":lines.append(line)
        character_flavor_text[act]=lines
        for n in character_traits[act].size():
            character_traits[act][n]=character_traits[act][n].replace("[/code]","[/color]")
    super._ready()
    if recital: Global.selected_level=prev

func _get_character_name()->String:
    if recital:return "seraphina"
    var key=str(Global.selected_character).get_file().get_basename().to_lower().trim_suffix("_sprite")
    return ALIASES.get(key,key)

func portrait(key):
    if key not in ACTS:return null
    var im=Image.new()
    if im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://Symphony/"+key+".bin"))!=OK:return null
    im.generate_mipmaps()
    picked="Cinematic "+key
    return ImageTexture.create_from_image(im)

func _transition_to_level()->void:
    if leaving:return
    leaving=true
    if recital:get_tree().set_meta("hall_guest",true)
    if is_instance_valid(opener):
        music_player=$MusicPlayer
    super._transition_to_level()
    if is_inside_tree():leaving=false

func _exit_tree():
    if is_instance_valid(opener) and not leaving:
        opener.queue_free()

func _setup_background()->void:
    var key=_get_character_name()
    var tex=portrait(key)
    if not tex:
        super._setup_background()
        return
    background.texture=tex
    background.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    if recital or Global.selected_level=="res://Symphony/hall.tscn":
        var tracks=Setlist.tracks()
        if tracks.size()>0:
            var intro=Setlist.decode(tracks[0])
            if intro:
                opener=AudioStreamPlayer.new()
                opener.name="RequiemOverture"
                opener.stream=intro
                opener.volume_db=-5
                if AudioServer.get_bus_index("Music")>=0:opener.bus="Music"
                Global.add_child(opener)
                music_player=opener
    var slot=ACTS.find(key)
    $ColorOverlay.color=Color("09031318")
    var wash=TextureRect.new()
    wash.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    var grad=GradientTexture2D.new()
    grad.gradient=Gradient.new()
    grad.gradient.colors=PackedColorArray([Color("070410ea"),Color("070410b0"),Color("07041000")])
    grad.gradient.offsets=PackedFloat32Array([0,0.35,0.68])
    wash.texture=grad
    $ColorOverlay.add_child(wash)
    wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    wash.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var heading=Label.new()
    heading.text=key.to_upper()+"     /     "+GENRE[slot]+" METAL"
    heading.position=Vector2(26,22)
    heading.add_theme_font_size_override("font_size",14)
    heading.modulate=Color(TINT[slot])
    add_child(heading)
    # Detach the content from the stretchable legacy container.
    $TraitsPanel.hide()
    var inset=Panel.new()
    inset.name="StatsInset"
    var style=StyleBoxFlat.new()
    style.bg_color=Color("100e19ce")
    style.border_color=Color(TINT[slot])
    style.border_width_left=2
    inset.add_theme_stylebox_override("panel",style)
    inset.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(inset)
    inset.position=Vector2(26,55)
    inset.size=Vector2(275,109)
    traits_label=RichTextLabel.new()
    traits_label.bbcode_enabled=true
    traits_label.scroll_active=false
    traits_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    traits_label.position=Vector2(11,7)
    traits_label.size=Vector2(261,98)
    traits_label.add_theme_font_size_override("normal_font_size",12)
    traits_label.add_theme_constant_override("line_separation",1)
    inset.add_child(traits_label)
    flavor_label.add_theme_font_override("font",ThemeDB.fallback_font)
    flavor_label.add_theme_constant_override("outline_size",2)
    flavor_label.add_theme_color_override("font_color",Color("fff5e8"))
    flavor_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    flavor_label.z_index=2
    loading_label.z_index=2
    for item in [loading_label,flavor_label]:
        item.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
        item.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
        item.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    loading_label.position=Vector2(26,262)
    loading_label.size=Vector2(340,68)
    loading_label.add_theme_font_size_override("font_size",33)
    flavor_label.position=Vector2(26,166)
    flavor_label.size=Vector2(271,91)
    flavor_label.add_theme_font_size_override("font_size",13)

func _start_loading_animation()->void:
    loading_label.modulate=Color.WHITE

func _show_continue_prompt()->void:
    ready_to_continue=true
    loading_label.text="CONTINUE"
    loading_label.modulate=Color.WHITE

# These two attack scripts preload their own scenes for bonus projectiles.
# Resolve the cycles on the main thread before the background scene request.
var warm=[]
func _start_level_loading()->void:
    if DisplayServer.get_name()=="headless":
        set_process(false)
        await get_tree().process_frame
        await get_tree().process_frame
        _fallback_direct_load()
        return
    for path in ["res://Player/Attack/ice_spear.tscn","res://Player/Attack/ice_spikes.tscn"]:
        warm.append(load(path))
    super._start_level_loading()
