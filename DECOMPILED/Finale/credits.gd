extends Node2D

# R11E. The film and credits use the same seven chapter positions as the Garage.
const P = preload("res://Career/progression.gd")
const CAST = preload("res://Player/performer.gd")
const SCORE = preload("res://Finale/requiem.ogg")
const FILMS = [
    ["Axel","FIRST ON THE BILL","The barricade","ff6352","A hand pokes through the rail. Two fingers, horns up.","Axel pulls the kid over. She hands him a flyer.","“We go on at nine. You coming?”","At eight fifty, Axel is first in line.","She sings one note. All twelve lost voices fall quiet.","Axel knows the thirteenth now. He holds the mic for her."],
    ["Lucias","THAW","The north window","86ddff","For nine winters, Lucias has slept through sunrise.","Tonight he waits by the last candle.","He blows it out. The lake cracks like a snare.","For once, he leaves the curtains open.","Under the ice, someone finishes his oldest lullaby.","He hums the first verse again. Slower, so she can join in."],
    ["Brutus","PETROL MONEY","Last orders","ffad47","Brutus lines the empties up along the bar.","One short of a tank of petrol. He counts again.","A bottle rolls out from under the drummer.","The bus makes it home on the smell of that last pint.","The last bottle fogs up from the inside.","He lifts the cap. A held breath escapes, singing."],
    ["Aiden","GUIDING LIGHT","The service road","ffda78","Past the last streetlight, the road forks six ways.","Aiden plants his spear where the signs used to be.","One pair of headlights. Then another. Then a hundred.","The last van in carries the band that opens tomorrow.","He calls the roll. One name still hurts to say.","Far above the spear, a missing star answers."],
    ["Doug","BELOW THE FLOOR","The cellar steps","b7ef68","Someone downstairs keeps missing the change.","Doug lifts the latch and counts them in.","The whole building turns up in dressing gowns.","By dawn, the neighbours have a rhythm section.","From behind the door comes his own count, a beat ahead.","Doug comes in on four. This time they finish the song."],
    ["Jesse","SIDE TWO","The cutting room","ff799f","The master is ruined. One blank disc left.","Jesse sets the sharpest pick down beside it.","A small hand steals the pick and cuts a crooked groove.","He labels the record with her inky thumbprint.","A second groove winds in beside the first.","He drops two needles. The missing half plays back."],
    ["Malcolm","SHORE LEAVE","The harbour","4ce3cc","The ferry gives its last call. Malcolm has a ticket.","From the pub on the quay comes a terrible shanty.","They’ve got every word wrong. He knows all three verses.","He waves the ferry off and goes to teach them a fourth.","His empty berth hums the verse nobody lived to write.","Malcolm tears his ticket in two. “Make room, lads.”"],
    ["Xavier","HALF A BEAT","The empty hall","c29aff","Xavier used to leave the high part for his sister.","Tonight he plays it himself, eyes shut.","From the front row, a stranger finds the harmony.","He turns the amp down so he can hear her.","The high part comes back half a beat late. As always.","“You’re rushing,” his sister says. He laughs mid-chord."],
    ["Stryker","DEAD CHANNEL","The repair bench","55dafa","The stack takes six nights to put back together.","Stryker drills one last hole in the faceplate.","A single headphone jack. He locks the workshop door.","For once, the loudest man alive plays just for himself.","Channel thirteen lights up with nothing plugged in.","A heartbeat. He tunes the kick drum to match."],
    ["Kyle","NONREFUNDABLE","The chapel","ebadfa","Kyle arrives ten minutes late to his own funeral.","He asks the man at the door about the deposit.","“We did order the flowers, sir.”","He takes the wreath and laughs the whole walk home.","Someone starts clapping inside the empty coffin.","Kyle lifts the lid. The whole chapel gets to its feet."],
    ["Laurelei","WEATHER REPORT","The night train","8aaaff","Laurelei folds the last storm into her notebook.","The conductor asks for her ticket. The ink runs.","A little rain falls on the seat beside her.","He punches the ticket and lends her his umbrella.","A fingertip traces letters in the rain on the glass.","She writes back on the window. “I heard you too.”"],
    ["Artie","PUBLIC PROPERTY","Outside the venue","ff7662","Security locks the doors. Artie sits on the kerb.","He gives the borrowed chord back to the busker.","A milk van honks it. Three balconies answer.","By breakfast, the whole street has stolen it.","A thirteenth voice calls for a vote. “One more?”","Every window lights up. The motion carries."]
]
const NIGHT = Color("080814")
const MILK = Color("fff1d3")
const CUTS = [0.0,5.5,11.0,16.5,22.0,26.5,30.5,35.0]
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
    track.stream = SCORE
    track.volume_db = -9
    add_child(track)
    track.play()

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
    var sky = GradientTexture2D.new()
    sky.width = 4
    sky.height = 256
    sky.fill_to = Vector2(0,1)
    sky.gradient = Gradient.new()
    sky.gradient.offsets = PackedFloat32Array([0,0.34,0.65,1])
    sky.gradient.colors = PackedColorArray([NIGHT,Color("28203d").lerp(tint,0.13),tint.darkened(0.16),NIGHT])
    backdrop = sky
    pages = [row[4],row[5],row[8 if secret else 6],row[9 if secret else 7],
        [row[1],performer.to_upper(),"THE LOST CHOIR" if secret else "THE LAST CHORD"],
        ["METAL SURVIVORS","Created by Byron","The End of All Music   /   Finale score"],
        ["THANK YOU FOR PLAYING","New York   •   Mexico City   •   Johannesburg   •   Tokyo","San Francisco   •   Tampa   •   Oslo   •   Cairo","Sydney   •   São Paulo   •   Mumbai   •   Reykjavík"]]
    queue_redraw()

func _process(dt):
    if held or leaving: return
    if not is_equal_approx(float(clock),float(last_clock)):
        var requested = clampi(int(clock/4),0,6)
        elapsed = lerpf(CUTS[requested],CUTS[requested+1],clampf(clock/4.0-requested,0,1))
    # Keep advancing on a silent device, after the score ends or when it loops.
    var pos = track.get_playback_position()+AudioServer.get_time_since_last_mix()
    elapsed = minf(35.0,maxf(elapsed,pos) if track.playing and pos>elapsed and pos-elapsed<0.25 else elapsed+dt)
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
    if track.stream.get_length()>elapsed:
        track.play(elapsed)
        track.stream_paused = held
    else:
        track.stop()
    queue_redraw()

func _unhandled_input(event):
    if leaving or event.is_echo(): return
    var tap = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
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
    var f = ThemeDB.fallback_font
    while px>10 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>602:
        px-=1
    draw_string(f,Vector2(8,y+1),s,HORIZONTAL_ALIGNMENT_CENTER,624,px,Color(0,0,0,c.a*0.8))
    draw_string(f,Vector2(8,y),s,HORIZONTAL_ALIGNMENT_CENTER,624,px,c)

func anchor(x,y,zoom):
    draw_set_transform(Vector2(x,y),0,Vector2.ONE*zoom)

func skyline(t,shift,finale):
    draw_texture_rect(backdrop,Rect2(0,0,640,360),false)
    var moon = 442+shift*0.22
    glow(moon,109,157,Color(tint,0.64))
    draw_circle(Vector2(moon,109),42,Color(MILK,0.86),true,-1,true)
    if who in [1,9,10]:
        draw_circle(Vector2(moon-16,98),41,Color("362a48"),true,-1,true)
    for j in 69:
        var x = (j*193+17)%641
        var y = (j*j*7+23*j)%144
        draw_circle(Vector2(x,y),0.45+0.3*(j%3),Color(MILK,0.46+0.29*sin(t*2+j)))
    for layer in 3:
        var base = 178+layer*20
        var ink = tint.darkened(0.55+0.14*layer).lerp(NIGHT,0.36)
        for j in range(-3,25):
            var x = j*32+shift*(0.3+layer*0.21)
            var h = 17+abs((j*43+layer*19+who*13)%64)
            if who in [1,3,6,9]:
                shape([Vector2(x-35,base),Vector2(x+7,base-h),Vector2(x+59,base)],ink)
            else:
                box(x,base-h,33,h,ink)
                box(x+5,base-h-6,11,7,ink)
                for k in 4:
                    if (j+k+layer)%3==0 or (who==11 and finale):
                        box(x+5+k*6,base-h+6,3,6,Color(MILK,0.55 if finale else 0.22))
        box(0,base,640,145,ink)
    box(0,213,640,147,NIGHT)
    for j in 54:
        var dx = fmod(j*79.0+t*9,180)-90
        stroke(moon+dx,215+j,moon+dx+(j%11)*4+3,215+j,Color(tint,0.34-j*0.005))

func relic(t,late,answer):
    var c = Color("91ffed") if answer else tint
    var edge = c.lightened(0.45)
    var beat = 0.5+0.5*sin(t*4)
    glow(0,-50,119,Color(c,0.48))
    match who:
        0: # Handbill pinned to the rail
            for k in range(-5,6):
                stroke(20*k,-58,20*k,12,NIGHT,8)
            box(-115,-70,230,12,NIGHT)
            box(-115,-71,230,2,c)
            box(-32,-122,70,104,MILK)
            box(-28,-118,62,96,NIGHT)
            for k in 5: stroke(-22,-50+k*4,26-k*3,-50+k*4,c,2)
            draw_string(ThemeDB.fallback_font,Vector2(-26,-98),"LIVE",HORIZONTAL_ALIGNMENT_CENTER,58,14,MILK)
            draw_string(ThemeDB.fallback_font,Vector2(-26,-65),"09",HORIZONTAL_ALIGNMENT_CENTER,58,30,c)
            if late: glow(3,-80,45,Color(c,beat*0.6))
        1:
            box(-103,-178,9,185,NIGHT)
            box(95,-178,9,185,NIGHT)
            box(-99,-152,202,8,NIGHT)
            box(-5,-154,10,160,NIGHT)
            box(-105,-6,210,12,NIGHT)
            box(-15,-56,30,50,Color("cbc1c3"))
            box(6,-55,9,48,Color("766377"))
            stroke(0,-55,0,-64,NIGHT,3)
            if not late:
                glow(0,-75,64+beat*6,Color("ff9845"))
                shape([Vector2(-7,-67),Vector2(4*sin(t*7),-92),Vector2(7,-67),Vector2(0,-61)],MILK)
            else:
                for k in 17: glow(8*sin(k*0.35+t),-67-k*4,9,Color(edge,0.22))
        2:
            box(-118,-9,236,21,NIGHT)
            stroke(-119,-11,119,-11,edge,3)
            for k in range(-3,4):
                var x = k*28
                var h = 47+abs(k)*6
                box(x-11,-h,22,h-9,NIGHT)
                box(x-5,-h-23,10,25,NIGHT)
                box(x-6,-h-24,12,4,c)
                box(x-8,-h+9,16,19,c.darkened(0.48))
                stroke(x-7,-h+1,x-7,-h+8,MILK,2)
            if late: glow(0,-71,30+beat*8,edge)
        3:
            shape([Vector2(-160,16),Vector2(-5,-54),Vector2(5,-54),Vector2(160,16)],NIGHT)
            stroke(0,0,0,-131,NIGHT,7)
            shape([Vector2(-11,-119),Vector2(0,-165),Vector2(11,-119),Vector2(0,-107)],edge)
            glow(0,-141,44+9*beat,c)
            for k in (5 if late else 1):
                for side in [-1,1]: glow(side*(7+k*9),-42+k*10,10+k*3,MILK)
        4:
            box(-62,-148,124,150,NIGHT)
            box(-54,-140,108,140,c)
            box(-54,-140,38 if late else 98,140,NIGHT)
            for k in 6:
                box(-56-k*8,-42+8*k,112+16*k,8,NIGHT)
                box(-56-k*8,-42+8*k,112+16*k,1,edge)
            glow(45,-70,50+30*beat,Color(c,0.82))
        5:
            draw_circle(Vector2(0,-65),75,NIGHT)
            for k in 13: draw_arc(Vector2(0,-65),27+3*k,t+k*0.11,t+k*0.11+4.5,48,Color(c,0.56),1,true)
            draw_circle(Vector2(0,-65),23,c)
            draw_circle(Vector2(0,-65),4,NIGHT)
            stroke(74,-142,47,-81,MILK,5)
            if late: stroke(-80,-19,-37,-54,edge,4)
        6:
            for k in range(-2,3): box(k*48-6,-26,12,45,NIGHT)
            box(-135,-10,270,13,NIGHT)
            var x = 20+28*sin(t*0.4)
            var y = -49+3*sin(t*2)
            shape([Vector2(x-83,y),Vector2(x+73,y),Vector2(x+48,y+19),Vector2(x-64,y+19)],NIGHT)
            box(x-56,y-24,108,25,NIGHT)
            box(x-28,y-41,47,18,NIGHT)
            stroke(x,y-41,x,y-85,NIGHT,4)
            for k in 8: box(x-49+k*12,y-19,7,8,MILK)
            glow(x,y-84,16,c)
        7:
            for x in [-44,44]:
                if x>0 and not late: continue
                stroke(x,0,x,-103,NIGHT,6)
                stroke(x,-101,x+19,-116,NIGHT,10)
                draw_circle(Vector2(x+21,-118),10,NIGHT)
                draw_arc(Vector2(x+21,-118),10,3.5,6.2,16,edge,2,true)
                stroke(x-26,0,x+26,0,NIGHT,6)
                if late: glow(x+20,-118,26+12*sin(t*4+x),Color(c,0.65))
        8:
            box(-83,-130,166,134,NIGHT)
            draw_rect(Rect2(-78,-124,156,122),edge,false,2)
            for k in 9: draw_circle(Vector2(-60+k*15,-110),4,c)
            for k in 16: stroke(-70,-92+k*5,70,-92+k*5,Color(c,0.26))
            for k in 60:
                var y = -54+sin(k*0.49+t*6)*exp(-pow((k-30)/7.0,2))*beat*32
                stroke(k*2-60,y,k*2-58,y,c,3)
            glow(60,-110,17,MILK)
        9:
            shape([Vector2(-29,0),Vector2(-49,-99),Vector2(-24,-141),Vector2(24,-141),Vector2(49,-99),Vector2(29,0)],NIGHT)
            box(-4,-111,8,72,edge)
            box(-23,-93,46,8,edge)
            for k in 24:
                var a = TAU*k/24
                draw_circle(Vector2(46+30*cos(a),-37+34*sin(a)),6,edge if k%3 else c)
        10:
            for x in [-93,93]: box(x,-178,12,181,NIGHT)
            for k in 18:
                var x = (k*47)%163-75
                stroke(x,-159+k*3,x-12,-127+k*3,Color(edge,0.6))
            for s in [-1,1]:
                shape([Vector2(0,-68),Vector2(76*s,-87),Vector2(76*s,-20),Vector2(0,-4)],MILK)
                for k in 6: stroke(9*s,-58+7*k,62*s,-71+k*7,NIGHT,1)
            if late: glow(0,-64,52+beat*16,c)
        11:
            stroke(-90,-139,-90,5,NIGHT,7)
            box(-129,-128,78,8,NIGHT)
            glow(-90,-119,58,MILK)
            box(-32,-80,103,83,NIGHT)
            for k in 5: stroke(-25,-50+8*k,64,-50+8*k,Color(c,0.6))
            for k in 4: draw_circle(Vector2(-17+20*k,-66),4,c)
            if late: glow(53,-67,30,edge)

func _draw():
    if pages.is_empty(): return
    var shot = mini(6,int(clock/4))
    var q = clampf(clock/4-shot,0,1)
    var u = 0.5 if still else smoothstep(0.0,1.0,q)
    var t = 0.0 if still else elapsed
    var late = shot>=2
    var answer = secret and late
    var ink = Color("93ffe9") if answer else tint
    var drift = (u-0.5)*36*(1 if shot%2==0 else -1)
    skyline(t,drift,late)
    if shot<4:
        var sz = [155+35*u,221,382-47*u,237+28*u][shot]
        var cx = [148+drift,-82,147+drift,207-drift][shot]
        var floor_y = [239,260,348,254][shot]
        if shot!=1:
            var sheet = CAST.SHEETS[P.BAND[who]+"_sprite.png"]
            glow(cx,floor_y-sz*0.54,sz*0.72,Color(ink,0.57))
            var width = sz*288.0/272.0
            draw_texture_rect_region(sheet,Rect2(cx-width/2,floor_y-sz,width,sz),Rect2(0,0,288,272))
        var scale_prop = [0.84,1.46-0.17*u,0.96,1.05+u*0.07][shot]
        anchor(320+drift if shot==1 else 462+drift*0.6,242,scale_prop)
        relic(t,late,answer)
        anchor(0,0,1)
        if answer:
            for k in 13:
                var x = 385+k*13+sin(t+k)*8
                var y = 208-fmod(t*22+k*37,181)
                glow(x,y,9,Color(ink,0.72))
                stroke(x,y,x,y+5,Color(MILK,0.79),1.4)
    else:
        box(0,0,640,360,Color(NIGHT,0.85))
        glow(320,170,195,Color(ink,0.23))
    for k in 55:
        var x = fposmod(k*149+14*t+5*sin(t+k),640)
        var y = fposmod(k*61-t*(9+k%16),320)
        if who==10: stroke(x,y,x-3,y+10,Color(ink,0.46))
        else: draw_circle(Vector2(x,y),0.6+k%3*0.44,Color(ink,0.55))
    if shot<4:
        for k in 60: box(0,181+k*3,640,3,Color(NIGHT,smoothstep(0.0,0.73,k/60.0)))
        box(0,0,640,19,NIGHT)
        box(0,331,640,29,NIGHT)
        var label = row[2].to_upper() if shot<3 else ("THE LOST CHOIR" if secret else "AFTER THE SHOW")
        words(performer.to_upper()+"     /     "+label,270,12,ink)
        words(pages[shot],302,19,MILK)
    else:
        var span = 194 if still else 193*smoothstep(0.0,0.27,q)
        stroke(320-span,128,320+span,128,ink,1.4)
        if shot==4:
            words(pages[shot][2],111,12,ink)
            words(pages[shot][0],184,36 if still else 36+int(7*pow(1-q,7)),MILK)
            words(pages[shot][1],224,19,ink)
            glow(320-span+2*span*u,128,25,MILK)
        else:
            words(pages[shot][0],107,25,ink)
            for k in range(1,pages[shot].size()):
                words(pages[shot][k],147+k*28,15,MILK)
    var fade = smoothstep(0.0,0.095,q)
    if shot<6: fade *= 1.0-smoothstep(0.93,1.0,q)
    if not still and not held: box(0,0,640,333,Color(NIGHT,1-fade))
    var hint = "P  Resume" if held else "P  Pause"
    hint += "     M  Motion     R  Replay     "
    hint += "Enter  Next     Esc  Exit" if shot<6 else "Enter  Exit"
    if preview: hint += "     ← →  Cast     T  Route"
    words(hint,349,11,MILK)
    box(0,358,640*elapsed/35.0,2,ink)
