extends CanvasLayer
const L=preload("res://Career/legend_lines.gd")
const P=preload("res://Career/progression.gd")
const B=preload("res://Career/band.gd")
const Art=preload("res://Player/performer.gd")
const GOLD=Color("ffcb65")
const RED=Color("ff6656")
const ICE=Color("79f7ef")
static var enabled=true
var speaker=AudioStreamPlayer.new()
var artist=0
var venue=0
var hero
var card=Node2D.new()
var events=[]
var active=[]
var left=0.0
var branch=-1
var egg=false
var last_second=-1
var asking=false

static func mount(host,player,character):
    if P.key(character)=="seraphina":return null
    var stop=P.stops().find(host.get_parent().scene_file_path.get_file().get_basename())
    if stop<0 or not player: return null
    var radio=new()
    radio.name="Legends"
    radio.hero=player
    radio.artist=maxi(0,P.BAND.find(P.key(character)))
    radio.venue=stop
    host.add_child(radio)
    return radio

func _ready():
    layer=6
    process_mode=Node.PROCESS_MODE_PAUSABLE
    add_child(speaker)
    speaker.volume_db=-3
    if AudioServer.get_bus_index("Voice")>=0: speaker.bus="Voice"
    add_child(card)
    card.draw.connect(paint)
    card.visible=false
    set_process(false)

func say(who:int,tag:String,body:String,seconds:float=4.8,choice:bool=false):
    if not enabled or events.size()>=4: return
    events.append([who,tag,body,seconds,choice])
    if active.is_empty(): advance()

func voice_path(who:int,body:String):
    var role=P.BAND[who] if who>=0 else ("boss_"+P.stops()[venue] if who==-2 else "radio")
    return "res://Audio/Legends/"+role+"/"+body.sha256_text().left(16)+".mp3"

func advance():
    speaker.stop()
    asking=false
    active=[]
    if events.is_empty():
        card.visible=false
        set_process(false)
        return
    active=events.pop_front()
    left=active[3]
    asking=active[4]
    var path=voice_path(active[0],active[2])
    if FileAccess.file_exists(path):
        var audio=AudioStreamMP3.load_from_file(path)
        if audio and audio.get_length()>0:
            speaker.stream=audio
            speaker.play()
            left=maxf(left,audio.get_length()+0.23)
            active[3]=left
    card.position=Vector2(-1000,-1000)
    card.visible=true
    set_process(true)
    card.queue_redraw()

func clear():
    events.clear()
    advance()

func _process(dt):
    if not is_instance_valid(hero) or ("hp" in hero and hero.hp<=0):
        clear()
        return
    left-=dt
    var size=get_viewport().get_visible_rect().size
    card.position=Vector2(roundf((size.x-468)/2),size.y-132+roundf(10*pow(1-minf(1,(active[3]-left)/0.22),2)))
    card.modulate.a=clampf(minf(left*4,(active[3]-left)*6),0,1)
    if left<=0: advance()

func answer(index:int):
    if not asking: return
    branch=index
    advance()
    say(-1,P.CITIES[venue].to_upper()+"   /   ON AIR",L.CITIES[venue][5+index],5.6)

func _unhandled_input(e):
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_H:
                enabled=not enabled
                clear()
                if enabled: say(-1,"BAND RADIO","Back on air.   [H]  Silence banter",2.4)
            KEY_Y,KEY_U:
                if not asking: return
                answer(0 if e.keycode==KEY_Y else 1)
            _: return
        get_viewport().set_input_as_handled()
    elif asking and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
        var point=e.position-card.position
        if Rect2(54,44,410,23).has_point(point):
            answer(0 if point.x<259 else 1)
            get_viewport().set_input_as_handled()

func duet(second:bool):
    var peer=L.SECONDS[artist] if second else L.PARTNERS[artist]
    var pair=L.REPLIES[artist] if second else L.DUETS[artist]
    say(artist,"LIVE MIC",pair[0])
    say(peer,"BACKSTAGE",pair[1])

func tick(second:int):
    if second==last_second: return
    if second<last_second or second>last_second+4: clear()
    last_second=second
    if not enabled: return
    match second:
        3: say(artist,P.CITIES[venue].to_upper()+"    /    H  MUTE",L.PLAYERS[artist][1])
        26: duet(false)
        80: say(-1,P.CITIES[venue].to_upper()+"    /    ROAD STORY",L.CITIES[venue][2],11.0,true)
        118: say(-1,"TOUR RIDER   /   "+P.GENRES[venue].to_upper(),L.JOKES[venue][0],5.6)
        205: say(artist,"SOUND CHECK",L.PLAYERS[artist][2])
        402:
            say(-1,"LOST TAPE    /    %02d OF 12"%(venue+1),L.TAPES[venue][0],6.0)
        544: duet(true)
        742:
            if not egg: easter()
        1020: say(-1,"STAGE MANAGER","One more support act. Something’s eating the sound.")
    if not egg and second>135 and second<1060 and second%300<280 and second%300>15 and active.is_empty():
        if "guitars" in hero and hero.guitars and "kills" in hero.guitars and hero.guitars.kills>=666:
            easter()

func easter():
    egg=true
    say(-1,"PIRATE RADIO   /   66.6 FM",L.JOKES[venue][1],5.8)

func boss(slot:int):
    clear()
    var city=L.CITIES[venue]
    if slot==4:
        say(-2,city[0].to_upper()+"   /   HEADLINER",city[1] if branch<0 else city[7+branch],4.2)
        say(artist,"ANSWER BACK",L.PLAYERS[artist][3])
    else:
        say(-2,L.MINIS[venue][slot].to_upper()+"   /   SUPPORT "+str(slot+1),L.THREATS[venue][slot],4.3)

func words(body:String,x,y,width,px,color):
    var font=ThemeDB.fallback_font
    while px>8 and font.get_string_size(body,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px-=1
    card.draw_string(font,Vector2(x,y),body,HORIZONTAL_ALIGNMENT_LEFT,width,px,color)

func paint():
    if active.is_empty(): return
    var who=active[0]
    var ink=Color(B.COLOR[who]) if who>=0 else (RED if who==-2 else GOLD)
    var height=67 if asking else 46
    card.draw_rect(Rect2(0,0,468,height),Color("0c0915f2"))
    card.draw_rect(Rect2(0,0,3,height),ink)
    card.draw_rect(Rect2(4,height-1,464,1),Color(ink,0.54))
    if who>=0:
        var sheet=Art.SHEETS[P.BAND[who]+"_sprite.png"]
        card.draw_texture_rect_region(sheet,Rect2(5,1,47,44),Rect2(0,0,288,272))
    else:
        var sleeve=preload("res://Career/tour.gd").cover(venue)
        card.draw_texture_rect(sleeve,Rect2(7,3,40,40),false)
    var prefix=L.PLAYERS[who][0].to_upper()+"    /    " if who>=0 else ""
    words(prefix+active[1],55,16,404,11,ink)
    words(active[2],55,35,405,13,Color.WHITE)
    if asking:
        for j in 2:
            words(("[Y]  " if j==0 else "[U]  ")+L.CITIES[venue][3+j],55+205*j,59,201,12,ICE)
