extends Control

const CLOSED = preload("res://Ascension/case0.png")
const OPEN = preload("res://Ascension/case1.png")
const GOLD := Color("ffe157")
const DESIGN := Vector2(620,350)
var cards := []
var page := 0
var pages := 1
var later: Button
var prev: Button
var next: Button
var count: Label
var title_font: Font
var elapsed := 0.0
var revealed := false
var popped := false
var content := Control.new()
var sound := AudioStreamPlayer.new()

func _ready():
    size = DESIGN
    mouse_filter = MOUSE_FILTER_IGNORE
    texture_filter = TEXTURE_FILTER_LINEAR
    add_child(content)
    content.size = DESIGN
    content.mouse_filter = MOUSE_FILTER_IGNORE
    content.modulate.a = 0
    title_font = ThemeDB.fallback_font
    if ResourceLoader.exists("res://Font/metal lord.otf"):
        var loaded = load("res://Font/metal lord.otf")
        if loaded is Font:
            title_font = loaded
    get_parent().resized.connect(layout)
    layout()
    add_child(sound)
    sound.stream = latch_sound()
    sound.volume_db = -9
    if DisplayServer.get_name() != "headless":
        sound.play()

func layout():
    var available: Vector2 = get_parent().size
    var k := minf(available.x/DESIGN.x,available.y/DESIGN.y)
    scale = Vector2.ONE*k
    position = (available-DESIGN*k)*0.5

# Two short mechanical impacts. Local noise avoids consuming gameplay RNG.
static var latch: AudioStreamWAV
static func latch_sound() -> AudioStreamWAV:
    if latch:
        return latch
    latch=AudioStreamWAV.new()
    latch.mix_rate=22050
    latch.format=AudioStreamWAV.FORMAT_16_BITS
    var samples:=PackedByteArray()
    samples.resize(22050*2)
    var rng:=RandomNumberGenerator.new()
    rng.seed=471
    var noise:=0.0
    for i in 22050:
        var t:=i/22050.0
        var u:=t-0.24
        var hiss:=rng.randf_range(-1,1)
        noise=lerpf(noise,hiss,0.23)
        var v:float=(0.35*hiss+0.36*sin(t*2130))*exp(-46*t)
        if u>=0:
            v+=(0.74*sin(440*u+7*(1-exp(-55*u)))+noise)*exp(-10*u)
            v+=hiss*0.25*exp(-30*u)
        samples.encode_s16(i*2,int(30000*clampf(v,-1,1)))
    latch.data=samples
    return latch

func style(fill:Color, edge:Color, border:int) -> StyleBoxFlat:
    var box:=StyleBoxFlat.new()
    box.bg_color=fill
    box.border_color=edge
    box.set_border_width_all(border)
    box.set_corner_radius_all(10)
    return box

func label(parent:Control, value:String, rect:Rect2, px:int, tint:Color, metal:=false, centered:=false) -> Label:
    var l:=Label.new()
    parent.add_child(l)
    l.mouse_filter=MOUSE_FILTER_IGNORE
    l.position=rect.position
    l.clip_text=true
    l.text=value
    var font:=title_font if metal else ThemeDB.fallback_font
    l.add_theme_font_override("font",font)
    while px>9 and (font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>rect.size.x-3 or font.get_height(px)>rect.size.y):
        px-=1
    l.add_theme_font_size_override("font_size",px)
    l.add_theme_color_override("font_color",tint)
    l.add_theme_color_override("font_outline_color",Color("4c0b0b"))
    l.add_theme_constant_override("outline_size",3 if metal else 1)
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    if centered:
        l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    l.size=rect.size
    return l

func button(rect:Rect2, text_value:String) -> Button:
    var b:=Button.new()
    content.add_child(b)
    b.text=text_value
    b.add_theme_font_size_override("font_size",12)
    b.add_theme_color_override("font_color",GOLD)
    b.add_theme_stylebox_override("normal",style(Color("241827"),Color("a46836"),1))
    b.add_theme_stylebox_override("hover",style(Color("653220"),GOLD,2))
    b.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,GOLD,2))
    b.position=rect.position
    b.size=rect.size
    b.disabled=true
    b.mouse_entered.connect(func():
        if not b.disabled: b.grab_focus())
    return b

func card(icon:Texture2D, heading:String, description:String, tag:String) -> Button:
    var b:=button(Rect2(78,0,464,66),"")
    cards.append(b)
    b.tooltip_text=heading+"   /   "+description
    b.add_theme_stylebox_override("normal",style(Color("ac200f"),Color("f7b932"),3))
    b.add_theme_stylebox_override("hover",style(Color("eb3510"),Color("fff270"),3))
    b.add_theme_stylebox_override("focus",style(Color("f749121f"),Color("ffff63"),4))
    b.add_theme_stylebox_override("pressed",style(Color("80170d"),Color.WHITE,3))
    var bg:=Panel.new()
    bg.mouse_filter=MOUSE_FILTER_IGNORE
    b.add_child(bg)
    bg.position=Vector2(10,7)
    bg.size=Vector2(52,52)
    bg.add_theme_stylebox_override("panel",style(Color("140c17"),Color("ffb438"),1))
    var image:=TextureRect.new()
    bg.add_child(image)
    image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    image.mouse_filter=MOUSE_FILTER_IGNORE
    image.texture=icon
    image.position=Vector2(2,2)
    image.size=Vector2(48,48)
    var name_label:=label(b,heading,Rect2(72,5,282,26),20,Color("ffef66"),true)
    label(b,tag,Rect2(354,6,102,23),12,GOLD,false,true)
    var desc:=label(b,description,Rect2(72,31,380,30),12,Color("fff5df"))
    desc.add_theme_font_size_override("font_size",11)
    desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    desc.max_lines_visible=2
    desc.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    desc.size=Vector2(380,30)
    b.focus_entered.connect(func(): name_label.modulate=Color(1.15,1.18,1.4))
    b.focus_exited.connect(func(): name_label.modulate=Color.WHITE)
    return b

func finish(heading:String, hint:String, leave:Callable):
    pages=ceili(cards.size()/3.0)
    label(content,heading,Rect2(100,5,420,37),28,Color("ffeb43"),true,true)
    label(content,hint,Rect2(75,42,470,22),12,Color("ffe4b1"),false,true)
    later=button(Rect2(234,307,152,32),"Leave for later")
    later.pressed.connect(leave)
    prev=button(Rect2(78,307,88,32),"‹  Prev")
    next=button(Rect2(454,307,88,32),"Next  ›")
    count=label(content,"",Rect2(167,307,65,32),12,GOLD,false,true)
    prev.pressed.connect(turn.bind(-1))
    next.pressed.connect(turn.bind(1))
    prev.visible=pages>1
    next.visible=pages>1
    count.visible=pages>1
    turn(0)

func turn(step:int):
    page=posmod(page+step,pages)
    count.text="%d / %d" % [page+1,pages]
    var shown:=mini(3,cards.size()-3*page)
    var chain: Array = []
    for i in cards.size():
        var b:Button=cards[i]
        b.visible=(i>=page*3 and i<page*3+shown)
        if b.visible:
            b.position.y=185-(shown*76-10)*0.5+(i%3)*76
            chain.append(b)
    chain.append(later)
    for i in chain.size():
        var b:Button=chain[i]
        b.focus_neighbor_top=b.get_path_to(chain[posmod(i-1,chain.size())])
        b.focus_neighbor_bottom=b.get_path_to(chain[(i+1)%chain.size()])
        b.focus_neighbor_left=b.get_path_to(prev) if pages>1 else b.focus_neighbor_top
        b.focus_neighbor_right=b.get_path_to(next) if pages>1 else b.focus_neighbor_bottom
    for arrow in [prev,next]:
        arrow.focus_neighbor_top=arrow.get_path_to(chain[shown-1])
        arrow.focus_neighbor_bottom=arrow.get_path_to(chain[0])
        arrow.focus_neighbor_left=arrow.get_path_to(later)
        arrow.focus_neighbor_right=arrow.get_path_to(later)
    if revealed:
        chain[0].grab_focus()

func _process(delta):
    elapsed+=delta
    if not popped and elapsed>=0.24:
        popped=true
    if not revealed and elapsed>=0.52:
        revealed=true
        for b in cards+[prev,next,later]:
            b.disabled=false
        turn(0)
    var u:=smoothstep(0.36,0.62,elapsed)
    content.position.y=-52*(1-u)
    content.modulate.a=u
    queue_redraw()

func _draw():
    var u:=smoothstep(0.32,0.65,elapsed)
    var origin:=Vector2(310,167).lerp(Vector2(68,29),u)
    var side:=lerpf(145.0,60.0,u)+18*sin(PI*clampf((elapsed-0.24)/0.21,0,1))
    var glow:=clampf(1.0-absf(elapsed-0.26)*3.3,0,1)
    var center:=Vector2(310,167)
    for i in (16 if glow>0 else 0):
        var a:=TAU*i/16+elapsed*0.24
        var length:=130+35*sin(i*37.0)
        var dir:=Vector2.from_angle(a)
        draw_colored_polygon(PackedVector2Array([center,center+dir*length,center+dir.rotated(0.13)*length]),Color(1,0.55,0.05,0.26*glow))
    if popped and elapsed<1.06:
        var t:=(elapsed-0.24)/0.82
        draw_arc(center,10+240*t,0,TAU,80,Color(1,0.75,0.24,0.85*(1-t)),3,true)
        for i in 42:
            var dir:=Vector2.from_angle(i*2.4)
            var p:=center+dir*sqrt(t)*(95+160*absf(sin(i*23.2)))+Vector2(0,82*t*t)
            draw_line(p,p+dir*(5+i%12),Color(1,0.75+0.2*sin(i),0.33,1-t),2,true)
    if not popped:
        origin.x+=sin(elapsed*88)*4
    draw_texture_rect(OPEN if popped else CLOSED,Rect2(origin-Vector2.ONE*side/2,Vector2.ONE*side),false)
    if u>0:
        draw_texture_rect(OPEN,Rect2(522, -1,60,60),false,Color(1,1,1,u))
        for i in 18:
            var v:=fposmod(elapsed*0.45+i*0.37,1.0)
            var p:=Vector2(32+exp(-2*v)*sin(i*11.0)*29 if i%2 else 588+sin(i*7.0)*26,326-v*265)
            var c:=Color(1,0.73,0.24,u*sin(v*PI))
            draw_line(p-Vector2(0,3),p+Vector2(0,3),c,1.5,true)
            draw_line(p-Vector2(2,0),p+Vector2(2,0),c,1,true)
