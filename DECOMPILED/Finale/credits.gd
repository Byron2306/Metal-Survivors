extends Node2D

# R11F. The film and credits use the same seven chapter positions as the Garage.
const P = preload("res://Career/progression.gd")
const CAST = preload("res://Player/performer.gd")
const SONGS = ["res://Audio/Music/Built+To+Obey.MP3","res://Audio/Music/In+The+Nameless+Forest.MP3","res://Audio/Music/Apex+Crown+Extraction.MP3","res://Audio/Music/In+The+Name+Of+The+King+(Remix).MP3","res://Audio/Music/Void+Eternal.MP3","res://Audio/Music/Absolute+Power.MP3","res://Audio/Music/Celtic+Metal+March.MP3","res://Audio/Music/Ride+This+Squall+-+Part+3.MP3","res://Audio/Music/Apostate.MP3","res://Audio/Music/The+Nocturnal+Witness.MP3","res://Audio/Music/Prepare+for+Battle.MP3","res://Audio/Music/Ich+Bin+Krieg.MP3"]
const FOCUS = [Vector2(0.35,0.2),Vector2(0.74,0.48),Vector2(0.76,0.34),Vector2(0.70,0.21),Vector2(0.69,0.38),Vector2(0.49,0.11),Vector2(0.71,0.46),Vector2(0.68,0.60),Vector2(0.54,0.21),Vector2(0.57,0.14),Vector2(0.71,0.29),Vector2(0.62,0.20)]
const FILMS = [
    ["Axel","WHERE THE CROWD STOOD","The last stadium","ff6352","The Silence took the crowd one row at a time.","Axel climbed the barricade and gave them his voice.","He spent the last of it on a single, ragged note.","A hundred thousand voices carried it home.","A girl on the rail caught the note before it died.","Behind her, the missing rose to their feet."],
    ["Lucias","THE THIRTEENTH BELL","Lake of glass","86ddff","For nine winters the abbey lay beneath the ice.","Lucias knelt where the bell tower had gone under.","He struck the ice with the heel of his guitar.","At dawn, every bell in the valley rang.","Twelve bells rang. Then a thirteenth, deep below.","His mother was still down there, singing him to sleep."],
    ["Brutus","THE WEIGHT OF A NAME","The furnace","ffad47","They melted the city’s instruments into a single bell.","The first time Brutus struck it, the iron split.","He put his shoulder to the bell and roared into the crack.","Every stolen song poured out at once.","He read the names cast into the iron. One by one.","By the last name, the dead were reading with him."],
    ["Aiden","THE WATCHFIRES","The high pass","ffda78","The last convoy vanished in the mountain dark.","Aiden climbed above the clouds with one live ember.","He burned the shaft of his spear to keep it alive.","By sunrise, twelve fires marked the way home.","A light appeared on a peak no one had ever reached.","His brother was keeping watch on the other side."],
    ["Doug","UNDER THE EARTH","The sealed vault","b7ef68","The Silence buried a city with its heart still beating.","Doug pressed his ear to the stone and found the pulse.","He played until the weight of the mountain shifted.","The first child through the gates had never seen the sun.","A second pulse came from the empty tomb beside him.","He knew that rhythm. His father had taught it to him."],
    ["Jesse","THE FIRST RECORD","The red canyon","ff799f","The last masters burned before Jesse reached the vault.","He set a broken pick against the canyon wall.","For forty days he cut the songs he could remember.","Now the wind plays them back across the desert.","A second groove appeared beside the first.","The lost were recording their side of the war."],
    ["Malcolm","THE DROWNED CHOIR","The western sea","4ce3cc","Malcolm knew the names of every ship the sea had taken.","He steered into the gale and sang their roll call.","The sea rose on either side of the bow.","At first light, a hundred sails followed him into port.","His own ship answered from the bottom of the sea.","He sang until every man aboard remembered the way up."],
    ["Xavier","THE HIGH PART","The shattered hall","c29aff","Xavier had left her microphone standing for seven years.","Tonight he played the song they never finished.","At the high part, his hands fell still.","From the ruins, a thousand strangers sang her line.","Half a beat late. Just as he remembered.","His sister took the high part. He played them home."],
    ["Stryker","THE LAST TRANSMISSION","Relay thirteen","55dafa","Every receiver on earth had gone quiet.","Stryker wired the last tower straight into his amp.","The valves burned white. The whole grid went dark.","Then a radio in a hospital ward began to play.","A heartbeat came back on the dead channel.","He kept the line open until all twelve voices got through."],
    ["Kyle","THE UNBURIED","Field of names","ebadfa","Kyle found his own name on the last stone.","Beneath it, someone had carved the hour of his death.","When the hour came, he struck the opening chord.","By the final bar, every stone had split down the middle.","A hand reached up through the soil. He took it.","Behind him, the fallen stood for one last show."],
    ["Laurelei","THE STORM SHE KEPT","Above the cloud line","8aaaff","The storm had followed Laurelei since the night the sky fell.","At the summit she turned to face it.","She opened her hands and let the thunder through.","For the first time in years, the rain fell softly.","Inside the thunder she heard twelve voices calling.","She gave each one a lightning bolt to ride home."],
    ["Artie","THE AIR BELONGS TO US","The occupied city","ff7662","At midnight they cut the power to the last free station.","Artie stepped into the street with an unplugged guitar.","One window opened. Then a thousand.","By dawn the whole city knew the forbidden song.","A voice came through the tower they had torn down.","The prisoners of the Silence were broadcasting again."]
]
var plate = -1
var origin_sec = 0.0
var song_name = ""
var singer = -1
var controls = 3.0
var gold_font = SystemFont.new()
const NIGHT = Color("080814")
const MILK = Color("fff1d3")
const CUTS = [0.0,6.0,12.0,18.0,24.0,31.0,36.0,42.0]
@onready var wallet = get_node("/root/Global")
var track = AudioStreamPlayer.new()
var clock = 0.0
var elapsed = 0.0
var last_clock = 0.0
var pages = []
var secret = false
var performer = ""
var who = 0
var tint = MILK
var row = []
var leaving = false
var held = false
var still = false
var shine: Texture2D
var backdrop: Texture2D
var preview = false

func _ready():
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    var halo = GradientTexture2D.new()
    halo.fill = GradientTexture2D.FILL_RADIAL
    halo.fill_from = Vector2(0.5,0.5)
    halo.fill_to = Vector2(1,0.5)
    halo.width = 128
    halo.height = 128
    halo.gradient = Gradient.new()
    halo.gradient.offsets = PackedFloat32Array([0.0,0.18,0.55,1.0])
    halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.53),Color(1,1,1,0.13),Color(1,1,1,0)])
    shine = halo
    var args = OS.get_cmdline_user_args()
    preview = "--aftershow" in args
    if preview: get_tree().auto_accept_quit = false
    select_film(maxi(0,P.BAND.find(P.key(wallet.selected_character))),wallet.credits_route=="secret")
    gold_font.font_names = PackedStringArray(["DejaVu Serif","Liberation Serif","Georgia"])
    gold_font.font_weight = 700
    track.volume_db = -55
    if AudioServer.get_bus_index("Music")>=0: track.bus="Music"
    add_child(track)
    jump(0)

func _notification(what):
    if what == NOTIFICATION_WM_CLOSE_REQUEST and preview and not leaving:
        finish()

func finish():
    leaving = true
    release_score()
    if preview:
        await get_tree().create_timer(0.35,true,false,true).timeout
        get_tree().quit()
    else:
        wallet.return_home()

func release_score():
    track.stream_paused = false
    track.stop()
    track.stream = null

func _exit_tree():
    if is_instance_valid(track) and track.stream != null:
        release_score()

func select_film(index,choir):
    who = wrapi(index,0,FILMS.size())
    secret = choir
    row = FILMS[who]
    performer = row[0]
    tint = Color(row[3])
    var id = floori(who/4.0)
    if id!=plate:
        var img = Image.new()
        var data = FileAccess.get_file_as_bytes("res://Finale/sky%d.webp"%id)
        if not data.is_empty() and img.load_webp_from_buffer(data)==OK:
            backdrop = ImageTexture.create_from_image(img)
        else:
            backdrop = load("res://Finale/sky%d.webp"%id)
        plate = id
    if singer!=who:
        release_score()
        song_name = "Silence"
        for file in [SONGS[who],SONGS[1],SONGS[10]]:
            var clip = null
            if ResourceLoader.exists(file):
                clip = load(file)
            elif FileAccess.file_exists(file):
                clip = AudioStreamMP3.load_from_file(file)
            if clip is AudioStream and clip.get_length()>=42:
                track.stream = clip
                song_name = file.get_file().get_basename().replace("+"," ")
                origin_sec = maxf(0.0,minf(clip.get_length()*0.42,clip.get_length()-43.0))
                break
        singer = who
    controls = 2.8
    pages = [row[4],row[5],row[8 if secret else 6],row[9 if secret else 7],
        [row[1],performer.to_upper(),"THE LOST CHOIR" if secret else "THE LAST CHORD"],
        ["METAL SURVIVORS","Created by Byron",song_name],
        ["THANK YOU FOR PLAYING","New York   •   Mexico City   •   Johannesburg   •   Tokyo","San Francisco   •   Tampa   •   Oslo   •   Cairo","Sydney   •   São Paulo   •   Mumbai   •   Reykjavík"]]
    queue_redraw()

func _process(dt):
    if held or leaving: return
    if not is_equal_approx(float(clock),float(last_clock)):
        var requested = clampi(int(clock/4),0,6)
        elapsed = lerpf(CUTS[requested],CUTS[requested+1],clampf(clock/4.0-requested,0,1))
    # Keep advancing on a silent device, after the score ends or when it loops.
    var pos = track.get_playback_position()-origin_sec+AudioServer.get_time_since_last_mix()
    controls = maxf(0,controls-dt)
    var envelope = smoothstep(0.0,1.25,elapsed)*(1.0-smoothstep(35.3,41.9,elapsed))
    track.volume_db = -7.5+linear_to_db(maxf(0.0001,envelope))
    if elapsed>=42.0 and track.playing: track.stop()
    elapsed = minf(42.0,maxf(elapsed,pos) if track.playing and pos>elapsed and pos-elapsed<0.25 else elapsed+dt)
    var section = 0
    while section<6 and elapsed>=CUTS[section+1]:
        section+=1
    clock = 4.0*(section+inverse_lerp(CUTS[section],CUTS[section+1],elapsed))
    last_clock = clock
    queue_redraw()

func jump(n):
    elapsed = CUTS[clampi(n,0,6)]
    clock = 4.0*clampi(n,0,6)
    last_clock = clock
    if track.stream and track.stream.get_length()>elapsed+origin_sec:
        if elapsed==0: track.volume_db=-70
        track.play(elapsed+origin_sec)
        track.stream_paused = held
    else:
        track.stop()
    queue_redraw()

func _unhandled_input(event):
    if leaving or event.is_echo(): return
    var tap = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
    controls = 2.8
    if event is InputEventKey and event.pressed:
        match event.keycode:
            KEY_P:
                held = not held
                track.stream_paused = held
                queue_redraw()
                return
            KEY_M:
                still = not still
                queue_redraw()
                return
            KEY_R:
                jump(0)
                return
            KEY_LEFT, KEY_RIGHT, KEY_T:
                if preview:
                    var step = 0 if event.keycode==KEY_T else (1 if event.keycode==KEY_RIGHT else -1)
                    select_film(who+step,not secret if step==0 else secret)
                    jump(0)
                    return
    var advance = tap or event.is_action_pressed("ui_accept")
    if event.is_action_pressed("ui_cancel") or (advance and clock>=24):
        finish()
    elif advance and (elapsed>0.35 or held):
        jump(int(clock/4)+1)

func box(x,y,w,h,c):
    draw_rect(Rect2(x,y,w,h),c)

func stroke(x,y,u,v,c,w=1.0):
    draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func shape(points,c):
    draw_colored_polygon(PackedVector2Array(points),c)

func glow(x,y,r,c):
    draw_texture_rect(shine,Rect2(x-r,y-r,2*r,2*r),false,c)

func words(s,y,px,c):
    var f = gold_font if px>=18 else ThemeDB.fallback_font
    while px>10 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>602:
        px-=1
    draw_string(f,Vector2(8,y+1),s,HORIZONTAL_ALIGNMENT_CENTER,624,px,Color(0,0,0,c.a*0.8))
    draw_string(f,Vector2(8,y),s,HORIZONTAL_ALIGNMENT_CENTER,624,px,c)

func atmosphere(t,shot,focus,ink):
    var wind = sin(t*0.8+who)*9
    var flare = exp(-pow((t-18.3)/0.55,2))
    glow(focus.x,focus.y,112+flare*94,Color(ink,0.17+0.06*sin(t*3)+0.31*flare))
    if who in [6,8,10]:
        for strike in [3.6,8.2,14.9,18.3,22.5]:
            var age = t-strike
            if age<0 or age>0.7: continue
            var v = exp(-age*6)
            var start = Vector2(focus.x+104*sin(strike*3),-8)
            for k in 14:
                var tip = Vector2(start.x+18*sin(strike+k*9.16),start.y+14)
                draw_line(start,tip,Color(ink,0.42*v),5,true)
                draw_line(start,tip,Color(MILK,v),1.6,true)
                start = tip
            glow(start.x,start.y,175,Color(ink,0.72*v))
    elif who==3:
        for k in 6:
            var pt = Vector2(456-k*68,95+22*k+sin(k*4)*17)
            glow(pt.x,pt.y,24+sin(t*7+k)*5,Color(ink,smoothstep(11+k,13+k,t)))
    for k in 12:
        var pos = Vector2(fposmod(k*177+wind+t*(8+k*0.8),900)-130,220+31*sin(t*0.58+k*2.71))
        draw_texture_rect(shine,Rect2(pos-Vector2(149,32),Vector2(298,64)),false,Color(ink,0.08))
    if shot==3:
        for k in (13 if secret else 1):
            var birth = smoothstep(18+k*0.16,20+k*0.16,t)
            var pt = focus+Vector2(sin(k*2.4+t*0.35)*k*13,cos(k*2.4+t*0.35)*k*6-38*birth)
            glow(pt.x,pt.y,38,Color(ink,0.76*birth))
            glow(pt.x,pt.y,9,Color(MILK,birth))

func weather(t,ink):
    var rain = who in [6,8,10]
    var snow = who in [1,9,7]
    for k in 82:
        var depth = pow((k%17)/17.0,2)
        var speed = 14+100*depth
        var x = fposmod(157*k+t*(8+depth*24)+sin(t*1.3+k)*11,680)-20
        var y = fposmod(61*k+t*speed*(4 if rain else (0.48 if snow else -1)),400)-20
        var alpha = 0.28+0.17*sin(k+t*2.1)
        if rain:
            x = fposmod(x-t*speed*2+9000,680)-20
            stroke(x,y,x-3-depth*7,y+7+depth*16,Color(MILK,alpha*0.53),0.7+depth)
        else:
            glow(x,y,2+depth*7,Color(ink if not snow else MILK,alpha))
            if not snow and depth>0.24: stroke(x,y,x-1,y+depth*4,Color(MILK,alpha),1)

func _draw():
    if pages.is_empty() or not backdrop: return
    var shot = mini(6,int(clock/4))
    var q = clampf(clock/4-shot,0,1)
    var u = 0.55 if still else smoothstep(0,1,q)*0.65+0.35*q
    var t = 21.0 if still else elapsed
    var ink = Color("92faff") if secret and shot>=2 else tint
    var focus = FOCUS[who]
    var scale_cam = [1.03+0.16*u,1.85-0.43*u,1.15+0.26*u,1.4-0.37*u,1.04+0.09*u,1.13+0.05*u,1.18+0.06*u][shot]
    var view = Vector2(640,360)
    var offset = view*(1-scale_cam)*[Vector2(0.25,0.6),focus,Vector2(0.32,0.44),focus,focus,focus,focus][shot]
    var tile = backdrop.get_size()/2
    var start = Vector2(who%2,(who%4)/2)*tile+Vector2(5,5)
    draw_texture_rect_region(backdrop,Rect2(offset,view*scale_cam),Rect2(start,tile-Vector2(10,10)))
    var light = offset+view*scale_cam*focus
    atmosphere(t,shot,light,ink)
    if shot in [0,2,3]:
        var sheet = CAST.SHEETS[P.BAND[who]+"_sprite.png"]
        var walking = shot==0 and not still and q<0.64
        var frame = 1+int(t*8.4)%4 if walking else 0
        var height = [98+44*u,0,399+56*u,269-118*u][shot]
        var cx = [151 if still else -60+220*minf(1,q/0.64),0,180-48*u,188-27*u][shot]
        var feet = [276,0,412+27*u,283][shot]
        var width = height*288/272
        var rect = Rect2(cx-width*0.5,feet-height,width,height)
        var src = Rect2(frame*288,0,288,272)
        var pulse = 0.5+0.5*sin(t*2.4)
        draw_texture_rect(shine,Rect2(cx-width*0.64,feet-height*0.98,width*1.35,height*1.04),false,Color(ink,0.38+0.16*pulse))
        draw_texture_rect(shine,Rect2(cx-width*0.57,feet-height*0.15,width*1.14,height*0.21),false,Color.BLACK)
        draw_texture_rect_region(sheet,Rect2(rect.position+Vector2(1.4,-1),rect.size),src,Color(ink,0.68))
        draw_texture_rect_region(sheet,rect,src,Color.WHITE.lerp(ink,0.06+0.08*pulse))
        if shot>0:
            var hand = rect.position+rect.size*Vector2(0.43,0.58)
            var tip = rect.position+rect.size*Vector2(0.727,0.348)
            var spark = hand.lerp(tip,pow(0.5+0.5*sin(t*2.6),2))
            glow(spark.x,spark.y,19+30*pulse,Color(ink,0.58))
            if shot==3:
                for k in 26:
                    var v = fposmod(k*0.72+t*0.61,1)
                    var pt = tip.lerp(light,v)+Vector2(0,-sin(PI*v)*(31+26*sin(t+k)))
                    glow(pt.x,pt.y,6,Color(ink,sin(v*PI)*0.77))
    if shot>=4: box(0,0,640,360,Color(NIGHT,0.67 if shot==4 else 0.83))
    weather(t,ink)
    for k in 44:
        box(0,184+k*4,640,4,Color(NIGHT,smoothstep(0,34,k)*0.96))
    box(0,0,640,16,NIGHT)
    box(0,334,640,26,NIGHT)
    if shot<4:
        var a = 1.0 if still else smoothstep(0.03,0.20,q)*(1-smoothstep(0.89,1,q))
        var label = row[2].to_upper() if shot<3 else ("THE LOST CHOIR" if secret else "THE LAST CHORD")
        words(performer.to_upper()+"     /     "+label,269,12,Color(ink,a))
        words(pages[shot],304+4*(1-a),20,Color(MILK,a))
    elif shot==4:
        var reach = 232*smoothstep(0,0.36,u)
        stroke(320-reach,122,320+reach,122,ink,1.3)
        words(pages[4][2],105,13,ink)
        words(pages[4][0],190,36,MILK)
        words(pages[4][1],232,19,ink)
        glow(320+reach*(2*u-1),122,44,MILK)
    else:
        words(pages[shot][0],127,27,ink)
        for k in range(1,pages[shot].size()):
            words(pages[shot][k],159+k*27,15,MILK)
    if not still and not held:
        var shade = 1-smoothstep(0,0.09,q)
        if shot<6: shade+=smoothstep(0.91,1,q)
        box(0,0,640,334,Color(NIGHT,shade))
    if held or controls>0 or shot==6:
        var hint = ("P Resume" if held else "P Pause")+"    M Motion    R Replay    Enter Next    Esc Exit"
        if preview: hint+="    ← → Cast    T Route"
        words(hint if shot!=6 else "R Replay     /     Enter Exit",351,11,MILK)
    box(0,358,640*elapsed/42,2,ink)
