extends Node2D

# R11G. The film and credits use the same seven chapter positions as the Garage.
const P = preload("res://Career/progression.gd")
const CAST = preload("res://Player/performer.gd")
const CUES = {"axel":["res://Audio/Music/Rage+Quit+at+Last+Call.MP3","res://Audio/Music/_MACHINE+CODE_.MP3","res://Audio/Music/Apostate.MP3"],"lucias":["res://Audio/Music/In+The+Nameless+Forest.MP3","res://Audio/Music/Thorns+Upon+the+Cross.MP3","res://Audio/Music/Consumed+By+The+Iron-Cold+Flame.MP3"],"brutus":["res://Audio/Music/Apex+Crown+Extraction.MP3","res://Audio/Music/Blood+dripping+.MP3","res://Audio/Music/+Dissolution's+Victory+.MP3"],"aiden":["res://Audio/Music/In+The+Name+Of+The+King+(Remix).MP3","res://Audio/Music/Dragonborn.MP3","res://Audio/Music/The+Spirit+Of+The+Forest+ft+K.P.+Diem++(Remastered).MP3"],"doug":["res://Audio/Music/Void+Eternal.MP3","res://Audio/Music/Puppets+Of+The+Dark.MP3","res://Audio/Music/The+Nocturnal+Witness.MP3"],"jesse":["res://Audio/Music/Sin+City+Vixen.MP3","res://Audio/Music/She's+Sticky+Sweet.MP3","res://Audio/Music/Without+You.MP3"],"malcolm":["res://Audio/Music/Celtic+Metal+March.MP3","res://Audio/Music/𝗗𝗮𝗿𝗸+𝗚𝗼𝗱𝘀,+𝗙𝗶𝗲𝗿𝗰𝗲+𝗟𝗮𝗻𝗱𝘀.MP3","res://Audio/Music/Vercingetorix+–+An+Glao+Ghàidhealach.MP3"],"xavier":["res://Audio/Music/Ride+This+Squall+-+Part+3.MP3","res://Audio/Music/The+Illusion+Path.MP3","res://Audio/Music/2.This+Nigth.MP3"],"stryker":["res://Audio/Music/Ich+Bin+Krieg.MP3","res://Audio/Music/Absolute+Power.MP3","res://Audio/Music/Energy+Over+Mind.MP3"],"kyle":["res://Audio/Music/Turn+it+up!+Original.MP3","res://Audio/Music/Built+To+Obey.MP3","res://Audio/Music/Tiny+Tyrant.MP3"],"laurelei":["res://Audio/Music/Prepare+for+Battle.MP3","res://Audio/Music/Sigrun+warrior+queen.mp3.MP3","res://Audio/Music/Oh,+Vikings!.MP3"],"artie":["res://Audio/Music/Good+Boys+Rock.MP3","res://Audio/Music/Andy.MP3","res://Audio/Music/Letting+you+go.MP3"]}
const GENRE = ["Thrash Metal","Black Metal","Death Metal","Power Metal","Doom Metal","Glam Metal","Folk Metal","Prog Metal","Industrial Metal","Nu Metal","Viking Metal","Punk Rock","Symphonic Metal"]
const FOCUS = [Vector2(0.35,0.2),Vector2(0.74,0.48),Vector2(0.76,0.34),Vector2(0.70,0.21),Vector2(0.69,0.38),Vector2(0.49,0.11),Vector2(0.71,0.46),Vector2(0.68,0.60),Vector2(0.54,0.21),Vector2(0.57,0.14),Vector2(0.71,0.29),Vector2(0.62,0.20),Vector2(0.5,0.42)]
const FILMS = [
    ["Axel","THE LAST HIGHWAY","The fallout zone","ffd08b","The blast took the city. The sirens kept running.","Axel wired his guitar into the warning towers.","Three short chords. The old signal for all clear.","By dusk, the highway was black with people coming home.","A girl answered on a frequency dead since the blast.","Axel played until every bunker door stood open."],
    ["Lucias","THE THIRTEENTH BELL","Lake of glass","86ddff","For nine winters the abbey lay beneath the ice.","Lucias knelt where the bell tower had gone under.","He struck the ice with the heel of his guitar.","At dawn, every bell in the valley rang.","Twelve bells rang. Then a thirteenth, deep below.","His mother was still down there, singing him to sleep."],
    ["Brutus","THE WEIGHT OF A NAME","The gates of hell","ffad47","They melted the city’s instruments into a single bell.","The first time Brutus struck it, the iron split.","He put his shoulder to the bell and roared into the crack.","Every stolen song poured out at once.","He read the names cast into the iron. One by one.","By the last name, the dead were reading with him."],
    ["Aiden","THE WATCHFIRES","The high pass","ffda78","The last convoy vanished in the mountain dark.","Aiden climbed above the clouds with one live ember.","He burned the shaft of his spear to keep it alive.","By sunrise, twelve fires marked the way home.","A light appeared on a peak no one had ever reached.","His brother was keeping watch on the other side."],
    ["Doug","UNDER THE EARTH","The sealed vault","b7ef68","The Silence buried a city with its heart still beating.","Doug pressed his ear to the stone and found the pulse.","He played until the weight of the mountain shifted.","The first child through the gates had never seen the sun.","A second pulse came from the empty tomb beside him.","He knew that rhythm. His father had taught it to him."],
    ["Jesse","THE FINAL CURTAIN","The neon strip","ff66bd","They cast Jesse in gold when they thought he was dead.","He found his old stage in the shadow of the statue.","One chord blew every bulb on the strip.","In the dark, the crowd sang every word back to him.","The statue lowered its guitar. Jesse heard a count of four.","His old band came in together, just as they’d rehearsed."],
    ["Malcolm","THE NAMES IN STONE","The elder grove","bbec83","Every stone carried the name of a family lost at sea.","Malcolm sang the roll call beneath the oldest oak.","By the final verse, the whole valley had joined in.","That spring, every name in the grove had a living voice.","A drowned crew answered from beneath the roots.","He kept singing until the last man stepped into daylight."],
    ["Xavier","THE HIGH PART","The lunar dome","c29aff","Xavier had left her microphone standing for seven years.","Tonight he played the song they never finished.","At the high part, his hands fell still.","Across the crater, every dome lit up in harmony.","Half a beat late. Just as he remembered.","His sister took the high part. He played them home."],
    ["Stryker","THE LAST TRANSMISSION","Relay thirteen","55dafa","Every receiver on earth had gone quiet.","Stryker wired the last tower straight into his amp.","The valves burned white. The whole grid went dark.","Then a radio in a hospital ward began to play.","A heartbeat came back on the dead channel.","He kept the line open until all twelve voices got through."],
    ["Kyle","NO VACANCY","The motel district","ff945a","Kyle grew up in Room Six, above the pawn shop.","The night the city fell, he hid his first tape in the wall.","He found it still wound to the start of side two.","By sunrise, the whole block was shouting the words.","The tape ran out. His brother’s voice kept going.","For the first time since the blackout, Room Six lit up."],
    ["Laurelei","THE STORM SHE KEPT","The frozen fjord","8aaaff","The storm had followed Laurelei since the night the sky fell.","On the steps of the longhall she turned to face it.","She opened her hands and let the thunder through.","For the first time in years, the rain fell softly.","Inside the thunder she heard twelve voices calling.","She gave each one a lightning bolt to ride home."],
    ["Artie","THE AIR BELONGS TO US","The scrapyard","ff7662","At midnight they cut the power to the last free station.","Artie climbed the scrap heap with an unplugged guitar.","One window opened. Then a thousand.","By dawn the whole city knew the forbidden song.","A voice came through the tower they had torn down.","The prisoners of the Silence were broadcasting again."],
    ["Seraphina","THE EMPTY SEAT","Vienna","ffc776","Every night, she left one seat empty for her sister.","At the last chord, someone took her hand.","The choir rose through the roof before the dust fell.","At dawn she laid her guitar where her sister used to sit.","One voice stayed behind, singing their childhood duet.","For the first time in a century, she took the lower part."]
]
var plate = -1
var portrait_id = -1
var portraits: Texture2D
var cue_path = ""

func atlas(id):
    if id==10:
        var art=Image.new()
        art.load_png_from_buffer(FileAccess.get_file_as_bytes("res://World/curtain.bin"))
        return ImageTexture.create_from_image(art)
    var path = "res://Finale/cinema%d.webp"%id
    if FileAccess.file_exists(path):
        var img = Image.new()
        if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))==OK:
            return ImageTexture.create_from_image(img)
    return load(path)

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
        backdrop = atlas(7+id)
        plate = id
    var pair = 6 if who==1 else floori(who/2.0)
    if who==12: pair=10
    if pair!=portrait_id:
        portraits = backdrop if pair==10 else atlas(pair)
        portrait_id = pair
    if singer!=who or who==12:
        release_score()
        song_name = "Silence"
        cue_path = ""
        var score=preload("res://Symphony/setlist.gd")
        var songs=score.tracks() if who==12 else CUES[P.BAND[who]]
        if who==12 and secret and songs.size()>1:songs.push_front(songs.pop_at(1))
        for file in songs:
            if not ResourceLoader.exists(file) and not FileAccess.file_exists(file): continue
            var clip = null
            if who==12:clip=score.decode(file)
            elif ResourceLoader.exists(file):
                clip = load(file)
            elif FileAccess.file_exists(file):
                clip = AudioStreamMP3.load_from_file(file)
            if clip is AudioStream and clip.get_length()>=42:
                cue_path = file
                track.stream = clip
                song_name = file.get_file().get_basename().replace("+"," ")
                origin_sec = maxf(0.0,minf(clip.get_length()*0.42,clip.get_length()-43.0))
                if who==12:origin_sec=minf(62.0,maxf(0,clip.get_length()-43.0))
                break
        singer = who
    controls = 2.8
    pages = [row[4],row[5],row[8 if secret else 6],row[9 if secret else 7],
        [row[1],performer.to_upper(),"THE LOST CHOIR" if secret else "THE LAST CHORD"],
        ["METAL SURVIVORS","Created by Byron",GENRE[who]+"    /    "+song_name],
        ["THANK YOU FOR PLAYING","New York   •   Mexico City   •   Johannesburg   •   Tokyo","San Francisco   •   Tampa   •   Oslo   •   Cairo","Sydney   •   São Paulo   •   Mumbai   •   Reykjavík   •   Vienna"]]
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
    if who in [8,9]:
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
    var rain = who in [8,9]
    var snow = who in [1,7,10]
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
    var view = Vector2(640,360)
    var art = backdrop
    var tile_id = who%4
    var scale_cam = [1.04+0.18*u,1.09-0.08*u,1.01+0.07*u,1.65-0.64*u,1.04+0.09*u,1.13+0.05*u,1.18+0.06*u][shot]
    if shot==1 or shot==2:
        art = portraits
        tile_id = 2*(who%2)+shot-1
        focus = Vector2(0.55,0.33) if shot==1 else Vector2(0.43,0.28)
    if who==12:
        tile_id=[0,1,3,2,2,0,2][shot] if secret else [0,1,2,3,3,2,3][shot]
        focus=Vector2(0.5,0.32 if shot<2 else 0.52)
    var tile = art.get_size()/2.0
    var start = Vector2(tile_id%2,floori(tile_id/2.0))*tile+Vector2(6,6)
    var area = tile-Vector2(12,12)
    var size = area*maxf(view.x/area.x,view.y/area.y)*scale_cam
    var offset = (view-size)*focus
    draw_texture_rect_region(art,Rect2(offset,size),Rect2(start,area))
    var light = offset+size*focus
    if shot==1 or shot==2:
        glow(530-u*330,195,132,Color(ink,0.07+0.07*sin(PI*u)))
    else:
        atmosphere(t,shot,light,ink)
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

