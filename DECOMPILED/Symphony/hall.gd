extends Node2D
const Art=preload("res://Symphony/art.gd")
const Floor=preload("res://World/tour_floor.gd")
const Pit=preload("res://World/black_pit.gd")
const NAMES=["The First Violin","The Prima Donna","The Marionette","The Organist"]
const SHAPES=[
[[530,213],[989,213],[1006,255],[919,308],[625,308],[531,265]],
[[135,213],[339,213],[339,266],[270,303],[153,272]],
[[1193,215],[1402,215],[1391,277],[1270,304],[1193,259]],
[[105,469],[217,438],[289,483],[244,540],[138,543],[95,510]],
[[1246,465],[1348,441],[1429,493],[1406,546],[1280,545],[1241,509]],
[[231,770],[463,744],[469,837],[404,877],[258,854]],
[[980,787],[1309,765],[1316,844],[1177,876],[982,852]]]
var host
var saved={}
var guest
var hero
var pit
var board
var rank=1
var evolved=false
var cooldown=0.55
var pulses=[]
var shots=[]
var traps=[]
var petals=0.0
var banner=Label.new()
var badge=Label.new()
var life=0.0
const Setlist=preload("res://Symphony/setlist.gd")
var music:AudioStreamPlayer
var playlist=[]
var current=-1
var effects=Node2D.new()
var immunity=0.0
var pulse_id=0

var singer=true
func _enter_tree():
    var practice=get_tree().get_meta("hall_guest",false)
    if practice:get_tree().remove_meta("hall_guest")
    if not practice and Global.selected_level=="res://Symphony/hall.tscn":
        singer=Global.career.Progress.key(Global.selected_character)=="seraphina"
        return
    host=Global.career
    for k in ["selected_character","selected_level","free_play","pending_tier","bare_next","triple_rack"]:
        saved[k]=Global.get(k)
    guest=Global.Profile.new()
    guest.data=host.data.duplicate(true)
    guest.data.run={}
    guest.limits=host.limits
    guest.transient=true
    guest.slot="Sandbox"
    guest.data.slot="Sandbox"
    Global.career=guest
    Global.free_play=true
    Global.selected_character="res://Symphony/seraphina_sprite.png"
    Global.selected_level="res://Symphony/hall.tscn"

func _exit_tree():
    if is_instance_valid(music) and music.get_parent()==Global:music.queue_free()
    if host:
        Global.career=host
        for key in saved: Global.set(key,saved[key])
        Global.sync_wallet()
    Art.library.clear()

func leave():
    Global.garage_results=false
    Global.garage_page=""
    get_tree().change_scene_to_file(Global.GARAGE)

func _ready():
    hero=$Player
    var src=Sprite2D.new()
    src.texture=Art.sheet("hall")
    src.centered=false
    src.position=Vector2(-614.4,-409.6)
    src.scale=Vector2(0.8,0.8)
    src.hide()
    add_child(src)
    board=Floor.new()
    board.name="TourFloor"
    if not board.prepare(src):
        push_error("Requiem floor could not be prepared")
        return
    add_child(board)
    pit=Pit.new()
    pit.name="BlackPit"
    pit.stage_key="hall"
    pit.ground=board
    pit.hero=hero
    pit.venue="Requiem Hall"
    pit.source_size=Vector2(1536,1024)
    pit.labels=["Organ","West box","East box","Glass","Glass","Piano","Strings"]
    pit.initial=Pit.traced(SHAPES)
    pit.detail=0
    add_child(pit)
    preload("res://World/chapel_depth.gd").install(self,board)
    if singer:engrave()
    effects.z_index=9
    effects.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    effects.draw.connect(paint)
    add_child(effects)
    var hud=CanvasLayer.new()
    hud.layer=4
    add_child(hud)
    for item in [banner,badge]:
        hud.add_child(item)
        item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        item.mouse_filter=Control.MOUSE_FILTER_IGNORE
        item.add_theme_font_size_override("font_size",11 if item==banner else 9)
        item.add_theme_constant_override("outline_size",4)
        item.modulate=Color("ffdf90")
    banner.size=Vector2(640,30)
    banner.position=Vector2(0,59)
    badge.size=Vector2(640,15)
    badge.position=Vector2(0,288)
    say("SERAPHINA","The ushers are dead. Seat yourselves.",4.5)
    playlist=Setlist.tracks()
    music=Global.get_node_or_null("RequiemOverture")
    if not music:
        music=AudioStreamPlayer.new()
        add_child(music)
        music.volume_db=-5
        if AudioServer.get_bus_index("Music")>=0: music.bus="Music"
    music.finished.connect(next_song)
    if music.playing:current=0
    else:change_track(0)
    refresh()

func next_song():
    change_track(current+1)

func change_track(index):
    if playlist.is_empty(): return
    for j in playlist.size():
        var slot=(index+j)%playlist.size()
        var path=playlist[slot]
        if not FileAccess.file_exists(path): continue
        var song=Setlist.decode(path)
        if song and song.get_length()>0:
            current=slot
            music.stream=song
            music.play()
            return

func say(who,line,seconds=3.4):
    life=seconds
    banner.text=who+"     /     "+line

var badge_time=0.0
func refresh():
    if not singer:
        badge.hide()
        return
    var count=hero.collected_upgrades.filter(func(u):return str(u).begins_with("tome")).size()
    if is_instance_valid(insignia):
        insignia.texture=engraving[1 if evolved else 0]
        insignia.tooltip_text="Dies Irae" if evolved else "Siren’s Aria  %d / 4"%rank
    var line="Dies Irae" if evolved else ("Aria %d/4    •    Tome %d/4"%[rank,count])
    if not evolved and rank==4 and "tome4" in hero.collected_upgrades:line+="    •    Open a boss chest"
    if line!=badge.text:
        badge.text=line
        badge_time=3.5

func choir():
    if not singer:return
    if rank==4 and not evolved and "tome4" in hero.collected_upgrades:
        evolved=true
        if name!="Aria" and not Global.career.data.run.is_empty():
            Global.career.data.run.dies_irae=true
            Global.career.data.run.evolutions+=1
            Global.career.award(50)
        cooldown=0.0
        say("DIES IRAE","The dead remember every word.",4)
        refresh()

func beat(sec):
    refresh()
    match sec:
        57:say("SERAPHINA","Three encores and still no sign of the support band.")
        159:say("PROGRAMME NOTE","The orchestra requests that you stop shouting for the demo.")
        300:say(NAMES[0],"A little sharper, if you please.")
        425:say("SERAPHINA","A letter dismissing the soprano? On the concert DVD? Classy.")
        600:say(NAMES[1],"I will not share my spotlight.")
        755:say("SERAPHINA","The children in the choir haven’t aged since the fire.")
        900:say(NAMES[2],"He holds my strings. Cut them.")
        1080:say(NAMES[3],"Every pipe is a name. Every name a prisoner.")
        1180:
            say("THE CONDUCTOR","No one leaves before the final chord.",5)
            strike_sound()
            change_track(0)

func strike_sound():
    var audio=AudioStreamPlayer.new()
    var wav=AudioStreamWAV.new()
    wav.mix_rate=22050
    wav.format=AudioStreamWAV.FORMAT_16_BITS
    var b=PackedByteArray()
    b.resize(66150)
    var random=RandomNumberGenerator.new()
    random.seed=13
    var low=0.0
    for i in 33075:
        var t=i/22050.0
        low=0.93*low+0.07*random.randf_range(-1,1)
        b.encode_s16(2*i,int(27000*exp(-3*t)*clampf(2.8*low+0.44*sin(240*t+12*(1-exp(-55*t))),-1,1)))
    wav.data=b
    audio.stream=wav
    if AudioServer.get_bus_index("SFX")>=0: audio.bus="SFX"
    add_child(audio)
    audio.finished.connect(audio.queue_free)
    audio.play()

func attack_cast(actor,kind,phase,stroke):
    var origin=actor.global_position
    var focus=hero.global_position
    var axis=origin.direction_to(focus)
    if kind<14 and shots.size()>7: return
    if kind in [15,16,17,18]:
        if kind==15 or (kind==18 and phase>=2):
            for j in [-1,0,1]:
                mark(focus+axis.orthogonal()*j*78,0.96+abs(j)*0.22,26,0)
        if kind==16 or (kind==18 and phase==3):
            for j in [-1,1]: mark(focus+Vector2(j*62,0),1.25,32,1)
        if kind==17 or (kind==18 and phase==3 and stroke%2==0):
            for j in 6: mark(focus+Vector2((j-2.5)*52,54*sin(stroke+j)),1.1+j*0.12,19,2)
    if kind<=14 or kind==18:
        var count=5+phase*2 if kind==18 else (5 if kind==14 else 1)
        var counter=preload("res://Utility/crowd_limit.gd").ledger(self)
        count=mini(count,counter.room(kind<14))
        for i in count:
            if not counter.reserve(kind<14):break
            var dir=axis.rotated((i-(count-1)*0.5)*0.26)
            shots.append([origin,dir*(104 if kind<14 else 143),2.8,6 if kind<14 else 11])

func mark(pos,delay,r,style):
    if traps.size()<20: traps.append([pos,delay,r,style,false])

func wound(pos,amount):
    if immunity>0 or hero.hp<=0:return
    immunity=0.52
    hero._on_hurt_box_hurt(amount,pos.direction_to(hero.global_position),0)

func _physics_process(dt):
    if not is_instance_valid(hero) or hero.hp<=0:return
    var pos=hero.global_position
    badge_time-=dt
    badge.modulate.a=1.0 if get_tree().get_meta("show_road_notes",false) else clampf(badge_time*2,0,1)
    petals+=dt
    life-=dt
    immunity-=dt
    banner.modulate.a=clampf(life*2,0,1)
    var level=hero.experience_level
    var new_rank=4 if level>=18 else (3 if level>=12 else (2 if level>=6 else 1))
    if singer and new_rank!=rank:
        rank=new_rank
        say("SIREN’S ARIA","Voice "+str(rank)+" joins the chorus.")
        refresh()
    cooldown-=dt
    if singer and cooldown<=0 and not hero.silent_run:
        pulse_id+=1
        if hero.get("soul"):hero.soul.cast()
        cooldown=maxf(0.48,(1.65-0.16*rank)*(1.0-hero.spell_cooldown))
        var target=pos+Vector2.RIGHT
        var nearby=INF
        for mob in get_tree().get_nodes_in_group("enemy"):
            var d=pos.distance_squared_to(mob.global_position)
            if d<nearby:
                nearby=d
                target=mob.global_position
        var angle=pos.angle_to_point(target)
        var reach=(92+rank*29)*(1.0+hero.spell_size)
        pulses.append([pos,0.0,reach,angle,{}])
        if evolved:
            for side in [-1,1]:pulses.append([pos+Vector2(46*side,-22),-0.14,reach*0.9,angle+side*1.8,{}])
    if pulses.size()>0:
        var mobs=get_tree().get_nodes_in_group("enemy")
        for wave in pulses.duplicate():
            wave[1]+=dt
            if wave[1]<0:continue
            var radius=wave[1]*375
            var outer_sq=(radius+21.0)*(radius+21.0)
            var inner=maxf(0.0,radius-21.0)
            var inner_sq=inner*inner
            for m in mobs:
                if not is_instance_valid(m) or m.is_queued_for_deletion() or wave[4].has(m):continue
                var off=m.global_position-wave[0]
                var dist_sq=off.length_squared()
                if dist_sq>outer_sq or dist_sq<inner_sq or not m.has_method("_on_hurt_box_hurt"):continue
                if not evolved and absf(angle_difference(wave[3],off.angle()))>1.05+rank*0.22:continue
                wave[4][m]=true
                m._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,m,int((8+rank*7)*hero.damage_multiplier),"aria",false),off.normalized(),1.2,"Dies Irae" if evolved else "Siren's Aria")
            if radius>wave[2]: pulses.erase(wave)
    for si in range(shots.size()-1,-1,-1):
        var a=shots[si]
        a[0]+=a[1]*dt
        a[2]-=dt
        if pos.distance_squared_to(a[0])<144:
            wound(a[0],a[3])
            a[2]=0
        if a[2]<=0:
            preload("res://Utility/crowd_limit.gd").ledger(self).release(a[3]==6)
            shots.remove_at(si)
    for ti in range(traps.size()-1,-1,-1):
        var t=traps[ti]
        t[1]-=dt
        if t[1]<=0 and not t[4]:
            t[4]=true
            if pos.distance_to(t[0])<=t[2]: wound(t[0],13)
        if t[1]<-0.38: traps.remove_at(ti)
    effects.queue_redraw()

func note(at,color,sz,rot):
    effects.draw_set_transform(at,rot,Vector2.ONE*sz)
    effects.draw_line(Vector2(2,1),Vector2(2,-10),color,1.5,true)
    effects.draw_polyline(PackedVector2Array([Vector2(2,-10),Vector2(6,-6),Vector2(5,-3)]),color,1.6,true)
    effects.draw_set_transform(at,rot-0.38,Vector2(sz,sz*0.62))
    effects.draw_circle(Vector2.ZERO,3.2,color)
    effects.draw_set_transform(Vector2.ZERO)

func paint():
    var center=hero.global_position
    for i in 42:
        var x=fposmod(53*i+petals*10+sin(i+petals)*14-center.x,690)-345
        var y=fposmod(i*137+petals*(10+i%8)-center.y,400)-200
        var p=center+Vector2(x,y)
        var w=Vector2.from_angle(i+petals)*2
        effects.draw_line(p-w,p+w,Color("ea375598") if i%3 else Color("ffe7a69a"),1.6,true)
    for a in shots:
        var dir=a[1].normalized()
        effects.draw_line(a[0]-dir*22,a[0],Color("ff234c77"),4,true)
        note(a[0],Color("fffeac"),1.25,a[1].angle()+PI*0.5)
    for t in traps:
        var p=t[0]
        var r=t[2]
        var tint=[Color("ff4944"),Color("b877ff"),Color("ffb42d")][t[3]]
        effects.draw_arc(p,r,0,TAU,28,Color("270720"),4,true)
        effects.draw_arc(p,r,0,TAU,28,tint,1.8,true)
        if t[1]>0:
            var lift=clampf(t[1]*79,0,98)
            effects.draw_line(p,p-Vector2(0,lift),Color(tint,0.65),1,true)
            var tex=Art.frame("cast",[7,14,15][t[3]])
            effects.draw_texture_rect(tex,Rect2(p-Vector2(20,20+lift),Vector2(40,40)),false,Color(1,1,1,0.85))
        else:
            for j in 13:
                var v=Vector2.from_angle(j*TAU/13)
                effects.draw_line(p-v*r*t[1]*3,p-v*r*t[1]*5,Color(tint,1+t[1]*2.5),3,true)
    if singer and not hero.silent_run:
        var ribbon=Vector2.from_angle(petals*2.2)
        singing_note(center+Vector2(36*ribbon.x,15*ribbon.y-18),0.18*sin(petals*3),0.93)
    for wave in pulses:
        if wave[1]<=0:continue
        var r=wave[1]*375
        var width=PI if evolved else 1.05+rank*0.22
        var base=wave[3]-width
        var col=Color("a4ffff") if evolved else Color("ffcd71")
        for lane in range(-2,3):
            var arc=PackedVector2Array()
            for i in 53:
                var a=base+2*width*i/52.0
                arc.append(wave[0]+Vector2.from_angle(a)*(r+lane*3+4*sin(6*a-petals*11)))
            if lane==0:effects.draw_polyline(arc,Color("af115544"),10,true)
            effects.draw_polyline(arc,Color(col,0.98 if lane==0 else 0.55),1.6 if lane==0 else 0.75,true)
        for i in 9:
            var a=base+2*width*(i+0.5)/9.0
            if r>16 and (not evolved or i%2==0):
                singing_note(wave[0]+Vector2.from_angle(a)*(r+4*sin(a*6-petals*11)),a,minf(1.16,r/65.0))
    if evolved:
        for j in range(-2,3):
            var p=center+Vector2(j*31,-51+abs(j)*7+4*sin(j+petals*3))
            effects.draw_texture_rect(Art.frame("cast",8),Rect2(p-Vector2(17,27),Vector2(34,51)),false,Color(0.62,1,1,0.57))

var insignia:TextureRect
var engraving=[]
func engrave():
    var im=Image.new()
    if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://World/aria_art.bin"))!=OK:
        push_error("Missing Aria artwork")
        return
    for j in 4:
        var cell=im.get_region(Rect2i((j%2)*627,0 if j<2 else 680,627,674 if j<2 else 574))
        cell.resize(128,128,Image.INTERPOLATE_LANCZOS)
        cell.generate_mipmaps()
        engraving.append(ImageTexture.create_from_image(cell))
    insignia=TextureRect.new()
    insignia.name="AriaCrest"
    insignia.custom_minimum_size=Vector2(24,24)
    insignia.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    insignia.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    insignia.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    hero.collectedWeapons.add_child(insignia)
    hero.collectedWeapons.move_child(insignia,0)
    insignia.texture=engraving[0]

func singing_note(at,angle,size):
    if engraving.is_empty():return
    effects.draw_set_transform(at,angle,Vector2.ONE*size)
    effects.draw_texture_rect(engraving[3 if evolved else 2],Rect2(-12,-12,24,24),false)
    effects.draw_set_transform(Vector2.ZERO)

