extends CanvasLayer
var rig
var screen := Control.new()
var opened := false
var selected := 0
const SECTIONS := [0,8,14,20,28]
const LABELS := ["Originals","Signatures I","Signatures II","Legend & Forbidden"]

func page() -> int:
    return SECTIONS.bsearch(selected,false)-1

func change_page(delta:int):
    selected=SECTIONS[posmod(page()+delta,4)]

func step(delta:int):
    var n=page()
    selected=SECTIONS[n]+posmod(selected-SECTIONS[n]+delta,SECTIONS[n+1]-SECTIONS[n])

var preview := false
var factor := 1.0
var inset := Vector2.ZERO
const GOLD := Color("ffc45b")
const WHITE := Color("fff3df")
const MUTED := Color("b7b1c9")
const DARK := Color("151220")
const MINT := Color("77ebd4")

func _ready():
    rig=get_parent()
    process_mode=Node.PROCESS_MODE_ALWAYS
    layer=108
    add_child(screen)
    screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
    screen.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    screen.draw.connect(paint)
    get_viewport().size_changed.connect(resize)
    resize()

func resize():
    var size:=get_viewport().get_visible_rect().size
    factor=minf(size.x/640.0,size.y/360.0)
    inset=(size-Vector2(640,360)*factor)/2
    screen.scale=Vector2.ONE*factor
    screen.position=inset
    screen.size=Vector2(640,360)

func _process(_delta):
    if not opened and not get_tree().paused and rig.hero.hp>0 and (rig.first or rig.prompt) and not rig.hero.cases.opened:
        rig.first=false
        rig.prompt=false
        open_rack()
    screen.queue_redraw()

func open_rack():
    if opened or get_tree().paused or rig.hero.hp<=0 or rig.hero.cases.opened:
        return
    opened=true
    get_tree().paused=true
    for i in rig.owned:
        if i not in rig.equipped:
            selected=i
            break
    screen.queue_redraw()

func close_rack():
    if opened:
        opened=false
        preview=false
        get_tree().paused=false
        if rig.hero.has_method("begin_set"): rig.hero.begin_set(rig.vow)
        screen.queue_redraw()

func confirm():
    if opened and rig.equip(selected):
        if get_node("/root/Global").triple_rack and rig.equipped.size()<rig.slots:
            for offset in range(1,rig.LIST.size()+1):
                var next_id=posmod(selected+offset,rig.LIST.size())
                if next_id not in rig.equipped:
                    selected=next_id
                    break
            screen.queue_redraw()
            return
        close_rack()

func card(i: int) -> Rect2:
    var local=i-SECTIONS[page()]
    return Rect2(14+154*(local%4),67+88*floori(local/4.0),150,85)

func _input(e):
    var key := e as InputEventKey
    var code:int = key.keycode if key and key.pressed and not key.echo else 0
    var click: bool = e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
    var point := Vector2.ZERO
    if click or e is InputEventMouseMotion or e is InputEventScreenTouch:
        point=(e.position-inset)/factor
    var tap: bool = click or (e is InputEventScreenTouch and e.pressed)
    var toggle := key!=null and key.pressed and not key.echo and key.keycode==KEY_G
    if not opened:
        if not get_tree().paused and (toggle or (tap and Rect2(212,331,216,29).has_point(point))):
            get_viewport().set_input_as_handled()
            open_rack()
        return
    if e is InputEventMouseMotion or tap:
        for i in range(SECTIONS[page()],SECTIONS[page()+1]):
            if card(i).has_point(point):
                selected=i
        if tap:
            for j in 4:
                if Rect2(14+154*j,36,150,27).has_point(point): selected=SECTIONS[j]
            if Rect2(470,311,158,43).has_point(point):
                confirm()
            elif Rect2(536,0,104,45).has_point(point):
                close_rack()
    elif toggle or code==KEY_ESCAPE or e.is_action_pressed("ui_cancel"):
        close_rack()
    elif key and key.pressed and not key.echo and key.keycode==KEY_F8 and OS.is_debug_build():
        preview=not preview
    elif code==KEY_Q or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_LEFT_SHOULDER):
        change_page(-1)
    elif code==KEY_E or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_RIGHT_SHOULDER):
        change_page(1)
    elif code==KEY_LEFT or e.is_action_pressed("ui_left"):
        step(-1)
    elif code==KEY_RIGHT or e.is_action_pressed("ui_right"):
        step(1)
    elif code in [KEY_UP,KEY_DOWN] or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_down"):
        var local=selected-SECTIONS[page()]
        if local>=4: selected-=4
        elif selected+4<SECTIONS[page()+1]: selected+=4
        else: selected=SECTIONS[page()]+local-2+4
    elif code in [KEY_ENTER,KEY_KP_ENTER] or e.is_action_pressed("ui_accept"):
        confirm()
    get_viewport().set_input_as_handled()

func text_at(s:String,x:float,y:float,size:int,c:Color,span:=0):
    var font=ThemeDB.fallback_font
    if span>0:
        while size>8 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>span:
            size-=1
        x+=(span-font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)/2
    screen.draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func paint():
    if not opened:
        if get_tree().paused or rig.hero.hp<=0:
            return
        screen.draw_rect(Rect2(212,331,216,29),Color("100d1ee0"))
        text_at("GUITARS  [G]",220,350,11,GOLD)
        for i in rig.equipped.size():
            var id=rig.equipped[i]
            screen.draw_texture_rect(rig.icon(id),Rect2(300+i*37,333,24,24),false)
            if id==6 or id==1 or id==7:
                var status=str(rig.shields) if id==6 else (str(ceili(rig.frost)) if id==1 else ("0" if rig.revived else "1"))
                text_at(status,324+i*37,351,10,WHITE)
        if rig.notice_time>0:
            var y = 49 if get_node("/root/Global").career.data.run.get("stage")=="finale" else 299
            screen.draw_rect(Rect2(122,y,396,26),DARK)
            text_at(rig.notice,122,y+18,13,MINT,396)
        return
    screen.draw_rect(Rect2(-inset/factor,screen.size+2*inset/factor),Color("100e19fa"))
    text_at("GUITAR VAULT",15,29,21,GOLD)
    text_at("EQUIPPED  %d / %d     •     UNLOCKED  %d / 28" % [rig.equipped.size(),rig.slots,rig.owned.size()],190,27,12,MUTED)
    text_at("CLOSE  [G]",536,27,12,WHITE,90)
    for j in 4:
        screen.draw_rect(Rect2(14+154*j,36,150,27),GOLD if page()==j else Color("302840"))
        text_at(LABELS[j],14+154*j,54,12,DARK if page()==j else WHITE,150)
    for i in range(SECTIONS[page()],SECTIONS[page()+1]):
        var area:=card(i)
        var p:=area.position
        var c:=Color(rig.LIST[i][1])
        var locked:bool=i not in rig.owned
        var chosen:bool=i in rig.equipped
        screen.draw_rect(area,Color("292238") if selected==i else Color("1c1928"))
        screen.draw_rect(area,c if selected==i else Color("40384e"),2 if selected==i else 1)
        screen.draw_texture_rect(rig.icon(i),Rect2(p+Vector2(44,2),Vector2(62,62)),false,Color(1,1,1,0.52 if locked and not preview else 1.0))
        var tag: String = "ON" if chosen else (("TEST" if preview else "LOCK") if locked else "")
        text_at(tag,p.x+6,p.y+15,10,MINT if chosen else MUTED)
        text_at(rig.LIST[i][0],p.x,p.y+78,13,c,150)
    var info=rig.LIST[selected]
    text_at(info[0].to_upper(),13,263,15,Color(info[1]),198)
    var unlock:String="Unlocked" if selected in rig.owned else info[3]
    if rig.save_failed: unlock="Save failed. Unlocks are temporary."
    text_at(unlock,213,263,12,MUTED,409)
    text_at(info[2],14,292,15,WHITE,612)
    var hint:="Next slots after chest rewards 1 and 3." if rig.slots<3 else "Guitars last until the run ends."
    if get_node("/root/Global").triple_rack:
        hint="Sandbox   •   Pick up to three. Press G to start early."
    if selected==27:
        hint="First pick replaces weapons. Later picks add a smaller pulse."
    text_at(hint,15,324,12,MUTED,438)
    var help:="Pages Q/E or LB/RB   •   Arrows + Enter."
    if OS.is_debug_build():
        help+="   F8  "+("Test on • unlocks paused" if rig.audition else ("Preview on" if preview else "Test locked"))
    text_at(help,15,345,11,GOLD if preview or rig.audition else MUTED,438)
    var action:="EQUIP"
    if selected in rig.equipped: action="EQUIPPED"
    elif rig.equipped.size()>=rig.slots: action="SLOTS FULL"
    elif selected not in rig.owned: action="TEST" if preview else "LOCKED"
    var can:=action in ["EQUIP","TEST"]
    screen.draw_rect(Rect2(470,311,156,40),GOLD if can else Color("3a3345"))
    text_at(action,470,337,15,DARK if can else MUTED,156)
