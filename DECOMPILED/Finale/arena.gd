extends Node2D
@onready var wallet=get_node("/root/Global")
const P = preload("res://Career/progression.gd")
const Foe = preload("res://Finale/foe.gd")
const ART = preload("res://Finale/arena.webp")
const SCORE = preload("res://Finale/requiem.ogg")
const MIDDLE := Vector2(320,180)
const STAGE := Rect2(-192,-108,1024,576)
const LIMITS := Rect2(-131,-40,902,440)
const GOLD := Color("ffca63")
const ICE := Color("61ffea")
const RED := Color("ff3959")
const ACTS := ["","I   /   DEAD AIR","II   /   CUT THE STRINGS","III   /   THE LAST CHORD"]
signal changetime(time)
var time := 0
var boss_spawned := true
var timer:Timer
var hero
var lead
var enemies := []
var restored := 0
var cleared := 0
var lap := 0
var format_id := ""
var backdrop:Texture2D
const Sleeve=preload("res://Career/tour.gd")
const Archive=preload("res://Career/collection.gd")
var elapsed := 0.0
var wait := 2.2
var echo := 0.0
var spawn := 3.0
var strike := 0.0
var grace := 0.0
var beat := 0
var warning := 0.0
var duration := 0.0
var mute := 0.0
var blast := 0.0
var zones := []
var rays := []
var rings := []
var finished := false
var secret := false
var move := 0
var sound := AudioStreamPlayer.new()
var filter := AudioEffectLowPassFilter.new()
var bus := ""
var overlay := Node2D.new()
var caption := "XIII    /    THE END OF ALL MUSIC"
var line := "Bring back the twelve voices."
var banner := 2.2

func _ready():
    process_mode=PROCESS_MODE_PAUSABLE
    add_to_group("enemy_spawner")
    format_id=wallet.career.mode
    secret=wallet.lost_mix and format_id==""
    if format_id=="rush":
        caption="BOSS RUSH   /   THIRTEEN HEADLINERS"
        line="No supporting acts. Beat the clock."
    elif format_id=="endless":
        caption="ENDLESS TOUR   /   LAP 01"
        line="Every twelve venues, the crowd gets heavier."
    if not wallet.career.finale_open(secret):
        wallet.return_home.call_deferred()
        return
    var loot=Node2D.new()
    loot.name="Loot"
    loot.add_to_group("loot")
    add_child(loot)
    hero=get_node_or_null("Player")
    if not hero:
        hero=load("res://World/player.tscn").instantiate()
        hero.position=Vector2(320,231)
        add_child(hero)
    if wallet.career.data.run.get("stage")!="finale": return
    changetime.connect(hero.change_time)
    if hero.has_node("Camera2D"):
        hero.get_node("Camera2D").global_position=MIDDLE
    overlay.z_index=24
    overlay.draw.connect(hud)
    var hud_layer=CanvasLayer.new()
    hud_layer.layer=3
    add_child(hud_layer)
    hud_layer.add_child(overlay)
    bus="LastChord"+str(get_instance_id())
    var slot=AudioServer.bus_count
    AudioServer.add_bus()
    AudioServer.set_bus_name(slot,bus)
    AudioServer.add_bus_effect(slot,filter)
    sound.stream=SCORE.duplicate()
    sound.stream.loop=true
    add_child(sound)
    sound.bus=bus
    mix()
    sound.play()

func _exit_tree():
    if bus!="":
        var slot=AudioServer.get_bus_index(bus)
        if slot>0: AudioServer.remove_bus(slot)

func mix():
    if format_id!="":
        filter.cutoff_hz=19000
        sound.volume_db=-9 if mute<=0 else -42
        return
    filter.cutoff_hz=300.0*pow(1.42,restored)
    sound.volume_db=-23+restored*1.4 if mute<=0 else -42

func node_at(i):
    return MIDDLE+Vector2.from_angle(-PI/2+i*TAU/12)*Vector2(329.6,180.8)

func summon(i):
    var e=Foe.new()
    var life=25+5*restored
    if i>=0: life=270+100*i+9*i*i if i<12 else 14400
    if format_id=="rush": life=roundi(life*1.22)
    if format_id=="endless":
        if i<0: life=40+cleared*4
        else: life+=lap*1850
    if wallet.career.plus and format_id=="": life=roundi(life*1.3)
    e.configure(i,life)
    if format_id=="endless": e.enemy_damage+=mini(30,lap*2)
    e.tint=Color.from_hsv(fmod(0.78+0.087*restored,1.0),0.66,1)
    e.position=node_at(i) if i>=0 else node_at(randi()%12)
    if i==12: e.position=Vector2(320,75)
    if e.position.distance_to(hero.position)<80: e.position=MIDDLE*2-e.position
    e.fallen.connect(fallen)
    enemies.append(e)
    add_child(e)
    if i<0: return
    lead=e
    if format_id=="endless":
        backdrop=Sleeve.cover(i)
        var path=Archive.TRACKS[i][lap%3]
        var stream=load(path) if ResourceLoader.exists(path) else SCORE
        if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
            sound.stream=stream.duplicate()
            sound.stream.loop=true
            sound.play()
    beat=0
    strike=1.3
    echo=0.8
    if i==12:
        e.movement.connect(transition)
        transition(1)
    else:
        caption=P.GENRES[i].to_upper()+"    /    "+P.CITIES[i].to_upper()
        line=preload("res://Career/legend_lines.gd").CITIES[i][0]+"    /    "+P.ALBUMS[i]
        banner=1.2

func transition(n):
    move=n
    caption="THE SILENCE    •    "+ACTS[n]
    line=["","No one remembers your name.","Take away the strings. What remains?","You. And everyone who came to hear you."][n]
    if n==3:
        var who=maxi(0,P.BAND.find(P.key(wallet.selected_character)))
        var voice=preload("res://Career/legend_lines.gd").PLAYERS[who%12]
        line="Seraphina    /    You cannot silence a choir." if P.key(wallet.selected_character)=="seraphina" else voice[0]+"    /    "+voice[4]
    banner=1.6
    strike=2.2
    warning=0
    zones.clear()
    beat=0
    rings.append([lead.position,0.0,ICE])

func fallen(e):
    enemies.erase(e)
    if finished or hero.hp<=0: return
    hero.guitars.slain()
    if e.index<0: return
    lead=null
    warning=0
    zones.clear()
    rings.append([e.position,0.0,GOLD])
    cleared+=1
    if format_id!="": wallet.career.data.run.champions=cleared
    if e.index==12:
        finished=true
        win.call_deferred()
        return
    restored+=1
    mix()
    wait=2.4 if restored==12 else 1.55
    banner=wait
    caption="%02d / 12    •    %s RETURNS"%[restored,P.GENRES[e.index].to_upper()]
    line="The needle drops. Something is listening." if restored==12 else "The mix grows louder."
    if format_id=="rush":
        wait=0.8
        banner=wait
        line="Split   "+wallet.career.Encore.clock(elapsed*1000)
    elif format_id=="endless":
        lap=int(cleared/12.0)
        restored=cleared%12
        wait=1.4
        banner=wait
        line="Next   /   "+P.CITIES[restored]+"     •     Lap %d"%(lap+1)
        if restored==0: caption="LAP %d COMPLETE    /    PRESSURE UP"%lap
    reward.call_deferred(e.position)

func reward(at):
    if not is_instance_valid(hero) or hero.hp<=0: return
    hero.heal(5 if format_id=="rush" else 9)
    if cleared%3==0 and (format_id!="endless" or hero.cases.drops.size()<4): hero.cases.drop(at)
    if format_id!="endless" or hero.experience_level<60:
        hero.calculate_experience(hero.calculate_experiencecap())

func win():
    if hero.hp<=0 or wallet.career.data.run.get("stage")!="finale": return
    if format_id=="rush":
        wallet.career.finish("win")
        wallet.return_home(true)
        return
    var route="secret" if secret else "standard"
    if wallet.career.finish("win",route):
        wallet.credits_route=route
        get_tree().paused=false
        get_tree().change_scene_to_file("res://Finale/credits.tscn")
    else:
        wallet.return_home(true)

func harm(n):
    if grace<=0 and hero.hp>0:
        grace=0.85
        hero._on_hurt_box_hurt(n,Vector2.ZERO,0)

# Each warning and its hit test share the same capsule endpoints and radius.
func telegraph():
    zones.clear()
    beat+=1
    duration=1.45-0.13*move
    warning=duration
    var target=hero.position
    var origin=lead.position
    var kind=(restored%3)+1 if move==0 else move
    var count=1+int(restored/4.0) if move==0 else 5
    match kind:
        1:
            zones.append([target,target,38.0])
            for i in count:
                var at=target+Vector2.from_angle(beat*1.7+i*TAU/count)*108
                zones.append([at,at,32.0])
        2:
            var dir=Vector2.from_angle(beat*PI/4)
            for i in range(-count,count+1):
                var center=target+dir.orthogonal()*i*88
                zones.append([center-dir*1200,center+dir*1200,14.0])
        3:
            var angle=origin.angle_to_point(target)
            for i in (count+3):
                zones.append([origin,origin+Vector2.from_angle(angle+TAU*i/(count+3))*1150,12.0])
            if move==3: zones.append([target,target,32.0])

func dangerous(at):
    for z in zones:
        var nearest=z[0] if z[0]==z[1] else Geometry2D.get_closest_point_to_segment(at,z[0],z[1])
        if at.distance_to(nearest)<=z[2]: return true
    return false

func silencing():
    return move>=2 and beat%3==1

func resolve():
    blast=0.22
    if dangerous(hero.position): harm(8+move*2)
    if silencing() and hero.hp>0:
        mute=2.5
        mix()
        hero.disable_random_weapon(mute)

func _physics_process(dt):
    if finished or not hero or hero.hp<=0 or wallet.career.data.run.get("stage")!="finale": return
    hero.position=hero.position.clamp(LIMITS.position,LIMITS.end)
    elapsed+=dt
    if format_id!="": wallet.career.live_seconds=elapsed
    if int(elapsed)!=time:
        time=int(elapsed)
        changetime.emit(time)
    grace-=dt
    banner-=dt
    blast-=dt
    if mute>0:
        mute-=dt
        if mute<=0: mix()
    for list in [rays,rings]:
        for item in list.duplicate():
            item[1]+=dt
            if item[1]>=0.55: list.erase(item)
    queue_redraw()
    overlay.queue_redraw()
    if not lead:
        wait-=dt
        if wait<=0: summon(restored)
        return
    spawn-=dt
    var cap=mini(36,22+lap*3) if format_id=="endless" else 22
    if format_id!="rush" and spawn<=0 and enemies.size()<cap:
        summon(-1)
        spawn=2.3-restored*0.09
        if format_id=="endless": spawn=maxf(0.44,1.4-cleared*0.04)
    # Status damage may remove either the actor or the current champion.
    for e in enemies.duplicate():
        e.tick_effects(dt,lead)
        if not lead: return
        if e.hp<=0: continue
        e.step(dt,lead.position if e._is_charmed else hero.position)
        e.position=e.position.clamp(LIMITS.position,LIMITS.end)
        if not e._is_charmed and e.guard<=0 and e.position.distance_to(hero.position)<e.radius+6:
            harm(e.enemy_damage)
    if not is_instance_valid(hero) or hero.hp<=0: return
    strike-=dt
    if strike<=0:
        telegraph()
        strike=3.9-0.56*move
        if format_id=="rush": strike-=0.42
        if format_id=="endless": strike=maxf(1.95,3.7-cleared*0.04)
    if warning>0:
        warning-=dt
        if warning<=0: resolve()
    echo-=dt
    if echo<=0 and lead.guard<=0 and hero.hp>0:
        echo=1.35 if move==0 else 1.0
        var start=hero.position if restored==0 else node_at(randi()%restored)
        rays.append([start,0.0,lead.position])
        var power=34+restored*12
        if format_id=="endless": power=34+mini(12,cleared)*12+lap*20
        if move>0 and secret: power+=48
        lead._on_hurt_box_hurt(power,Vector2.ZERO,0,"The Last Chord")

func _draw():
    draw_texture_rect(ART,STAGE,false)
    draw_rect(STAGE,Color(0.02,0,0.05,0.32 if mute>0 else 0.10))
    if backdrop:
        draw_texture_rect(backdrop,Rect2(182,42,276,276),false,Color(1,1,1,0.21))
    if move>0 and lead:
        var ink=[GOLD,Color("985aff"),Color("ff438a"),GOLD][move]
        for i in 12:
            var start=node_at(i)
            var t=fmod(elapsed*(0.52+move*0.12)+i/12.0,1)
            var center=start.lerp(lead.position,t)
            draw_line(start,lead.position,Color(ink,0.14),1,true)
            draw_circle(center,1.8,Color(ink,0.85))
    for i in 12:
        var at=node_at(i)
        var ink=ICE if secret else GOLD
        draw_circle(at,10,Color("170822"))
        draw_arc(at,9,0,TAU,24,ink if i<restored else Color("70507c"),2,true)
        if i<restored:
            draw_circle(at,3+sin(elapsed*5+i),ink)
            draw_arc(at,14+sin(elapsed*5+i)*3,0,TAU,24,Color(ink,0.45),1,true)
    for r in rings:
        draw_arc(r[0],r[1]*315,0,TAU,80,Color(r[2],1-r[1]/0.55),4,true)
    for r in rays:
        draw_line(r[0],r[2],Color(ICE,0.6-r[1]),6,true)
        draw_line(r[0],r[2],Color(GOLD,1-r[1]/0.55),2,true)
    if warning>0 or blast>0:
        for z in zones:
            var col=Color(RED,0.3+0.12*sin(elapsed*12)) if warning>0 else Color("ffdfa4bd")
            if z[0]==z[1]:
                draw_circle(z[0],z[2],col)
                draw_arc(z[0],z[2],0,TAU,48,RED,2,true)
                if warning>0: draw_arc(z[0],z[2]*warning/duration,0,TAU,48,Color.WHITE,1,true)
            else:
                draw_line(z[0],z[1],col,2*z[2],true)
                var edge=z[0].direction_to(z[1]).orthogonal()*z[2]
                for offset in [edge,-edge]: draw_line(z[0]+offset,z[1]+offset,RED,1.5,true)

func text_at(t,y,px,color):
    overlay.draw_string(ThemeDB.fallback_font,Vector2(0,y),t,HORIZONTAL_ALIGNMENT_CENTER,640,px,color)

func hud():
    if banner>0:
        overlay.draw_rect(Rect2(73,78,494,49),Color("100818ea"))
        text_at(caption,98,15,GOLD)
        text_at(line,117,12,Color.WHITE)
    if not lead: return
    overlay.draw_rect(Rect2(122,292,396,35),Color("0d0717ee"))
    var title="%02d / 12    •    "%restored + (P.GENRES[restored] if move==0 else "THE SILENCE    "+ACTS[move])
    if format_id=="rush": title="RUSH   %d/13   •   "%cleared+("THE SILENCE" if move else P.GENRES[restored])+"   •   "+wallet.career.Encore.clock(elapsed*1000)
    if format_id=="endless": title="LAP %d    /    %s    •    %d cleared"%[lap+1,P.GENRES[restored],cleared]
    if warning>0 and silencing(): title="MUTE IN %.1fs   /   ONE WEAPON   •   2.5s"%warning
    elif mute>0: title="MUTED   %.1fs    /    RECORDS STILL FIRING"%mute
    text_at(title,308,12,ICE if mute>0 else GOLD)
    overlay.draw_rect(Rect2(132,315,376,6),Color("593545"))
    overlay.draw_rect(Rect2(132,315,376.0*lead.hp/lead.maximum,6),ICE if lead.guard>0 else RED)
    if move>0:
        for i in [1,2]: overlay.draw_rect(Rect2(132+376.0*i/3,315,2,6),Color.WHITE)
