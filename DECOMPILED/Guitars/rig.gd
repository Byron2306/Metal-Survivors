extends Node2D

const Vault = preload("res://Guitars/vault.gd")
const SHEET = preload("res://Guitars/legendary.webp")
static var icons := {}
static func icon(i:int) -> Texture2D:
    if i<8: return ART[i]
    if not icons.has(i):
        var cell := SHEET.get_size()/Vector2(4,5)
        var tile := AtlasTexture.new()
        tile.atlas=SHEET
        tile.region=Rect2(Vector2((i-8)%4,(i-8)/4)*cell+Vector2.ONE,cell-Vector2(2,2))
        tile.filter_clip=true
        icons[i]=tile
    return icons[i]

const ART = [
    preload("res://Guitars/0.png"),preload("res://Guitars/1.png"),
    preload("res://Guitars/2.png"),preload("res://Guitars/3.png"),
    preload("res://Guitars/4.png"),preload("res://Guitars/5.png"),
    preload("res://Guitars/6.png"),preload("res://Guitars/7.png")]
# Title, colour, perk, permanent unlock condition.
const LIST = [
    ["Hellrunner","ff802f","Every 45 pixels you run, leave a fire trap that erupts after 0.6s.","Starter"],
    ["Cold Snap","6ae9ff","Block a hit and freeze nearby foes for 2s. Recharges in 10s.","Starter"],
    ["Bloodletter","ff536e","Every 12 kills restore 3 HP. At full health, release a blood nova.","Slay 100 enemies in one run"],
    ["Event Horizon","c38bff","Every 7s, drag enemies into a gravity well and crush them.","Reach level 15"],
    ["Grave Choir","a1fa60","Every 6 kills, a phantom strikes the nearest foe for 55 damage.","Evolve a weapon"],
    ["Thunderbolt","ffda46","Stand still for 1.5s to arc lightning through up to 6 enemies.","Starter"],
    ["Ribcage","ffe1ba","Every 15 kills, grow a bone shield that blocks a hit. Stack up to 3.","Claim two chests in one run"],
    ["Last Encore","fff4a4","Once per run, survive lethal damage at half HP with 4s of immunity.","Create a weapon union"]
] + Vault.EXTRA
var save_path := "user://guitar_vault.cfg"
var owned := [0,1,5]
var equipped := []
var slots := 1
var cases := 0
var kills := 0
var shields := 0
var revived := false
var grace := 0.0
var frost := 0.0
var well := 0.0
var still := 0.0
var distance := 0.0
var last_pos: Vector2
var hero
var menu
var marks := []
var sparks := []
var pending := []
var counter := {}
var notice := ""
var notice_time := 0.0
var first := true
var prompt := false
var save_failed := false
var audition := false

func _ready():
    hero = get_parent()
    top_level = true
    global_position = Vector2.ZERO
    z_index = 10
    process_mode = Node.PROCESS_MODE_PAUSABLE
    last_pos = hero.global_position
    if save_path=="user://guitar_vault.cfg":
        for i in LIST.size():
            if LIST[i][0] in get_node("/root/Global").career.data.guitars and i not in owned:
                owned.append(i)
    else:
        var file := ConfigFile.new()
        if file.load(save_path) == OK:
            for i in LIST.size():
                if i not in owned and file.get_value("guitars",LIST[i][0],false)==true:
                    owned.append(i)
    if save_path=="user://guitar_vault.cfg":
        var data = get_node("/root/Global").career.data
        if data.slot=="Sandbox" and OS.is_debug_build():
            owned.assign(range(LIST.size()))
            if get_node("/root/Global").triple_rack: slots=3
        if not data.run.get("free_play",true) and data.run.stage not in data.fragments:
            venue=Vault.P.stops().find(data.run.stage)
    menu = preload("res://Guitars/rack.gd").new()
    add_child(menu)

func unlock(i: int):
    if i in owned or audition:
        return
    owned.append(i)
    if save_path=="user://guitar_vault.cfg":
        if LIST[i][0] not in get_node("/root/Global").career.data.guitars:
            get_node("/root/Global").career.data.guitars.append(LIST[i][0])
        save_failed = not get_node("/root/Global").career.save()
    else:
        var file := ConfigFile.new()
        for id in owned:
            file.set_value("guitars",LIST[id][0],true)
        save_failed = file.save(save_path)!=OK
    announce("Unlocked   /   "+LIST[i][0] if not save_failed else "Save failed   /   unlocked for this run only")

func announce(message: String):
    notice = message
    notice_time = 3.0

func claimed(reward):
    cases += 1
    if reward is int:
        get_node("/root/Global").career.ascended(reward)
        unlock(7 if reward>=19 else 4)
    sync_new()
    if cases == 2:
        unlock(6)
    if cases in [1,3] and slots<3:
        slots += 1
        prompt = true

func equip(i: int) -> bool:
    if i<0 or i>=LIST.size() or i in equipped or equipped.size()>=mini(3,slots):
        return false
    if i not in owned:
        if not OS.is_debug_build() or not menu.preview:
            return false
        get_node("/root/Global").practice()
        audition = true
    equipped.append(i)
    match i:
        11:
            hero.xp_multiplier+=0.15
            prior_level=hero.experience_level
        16: hero.armor+=2
        19: hero.movement_speed*=1.15
        25:
            hero.hollow=true
            hero.maxhp=1
            hero.hp=1
            hero.damage_multiplier*=2
            if hero.healthBar:
                hero.healthBar.max_value=1
                hero.healthBar.value=1
        27:
            vow = equipped.size()==1 and hero.opening_waits

    announce(LIST[i][0]+"   /   tuned up")
    return true

func slain():
    get_node("/root/Global").career.slain()
    kills += 1
    for id in [10,12,17]:
        if id in equipped:
            counter[id]=counter.get(id,0)+1
            if counter[id]>={10:15,12:18,17:10}[id]:
                counter[id]=0
                if pending.count(id)<2: pending.append(id)
    if kills == 100:
        unlock(2)
    for id in [2,4,6]:
        if id not in equipped:
            continue
        counter[id] = counter.get(id,0)+1
        if counter[id] < {2:12,4:6,6:15}[id]:
            continue
        counter[id] = 0
        if id==6:
            shields = mini(shields+1,3)
        elif pending.count(id)<3:
            pending.append(id)

func block() -> bool:
    if grace>0:
        return true
    if 25 in equipped and ward<=0:
        ward=8.0
        grace=0.45
        guarded()
        return true
    if 1 in equipped and frost<=0:
        frost = 10.0
        grace = 0.35
        pending.append(1)
        guarded()
        return true
    if shields>0:
        shields -= 1
        grace = 0.35
        burst(6,hero.global_position,64)
        guarded()
        return true
    return false

func encore() -> bool:
    if 7 not in equipped or revived or hero.hp>0:
        return false
    revived = true
    hero.hp = maxi(1,ceili(hero.maxhp*0.5))
    if hero.healthBar:
        hero.healthBar.value = hero.hp
    grace = 4.0
    burst(7,hero.global_position,145)
    announce("LAST ENCORE   /   4s immunity")
    return true

func targets(pos: Vector2, reach: float, cap: int, exclude := []) -> Array:
    var result := []
    var closest := reach*reach
    for e in get_tree().get_nodes_in_group("enemy"):
        if not hero.ascensions.valid(e) or e in exclude:
            continue
        var d := pos.distance_squared_to(e.global_position)
        if d>closest:
            continue
        if cap==1:
            closest=d
            result=[e]
        else:
            result.append(e)
            if result.size()>=cap:
                break
    return result

func strike(e, power: int, id: int):
    if hero.ascensions.valid(e):
        e._on_hurt_box_hurt(maxi(1,roundi(power*hero.damage_multiplier)),Vector2.ZERO,0.0,LIST[id][0])

func burst(id: int, pos: Vector2, radius: float, end = null):
    if sparks.size()>=32:
        sparks.pop_front()
    sparks.append({"id":id,"pos":pos,"r":radius,"end":end,"age":0.0})

func nova(id: int, pos: Vector2, reach: float, power: int):
    burst(id,pos,reach)
    for e in targets(pos,reach,32):
        if id in [1,9] and e.has_method("_apply_status_effect"):
            e._apply_status_effect("freeze",0.3 if hero.ascensions.boss(e) else 2.0,{})
        if power>0:
            strike(e,power,id)

func discharge(id:=5):
    var start: Vector2 = hero.global_position
    var seen := []
    for n in 6:
        var found := targets(start,230 if n==0 else 120,1,seen)
        if found.is_empty():
            break
        var e=found[0]
        seen.append(e)
        burst(id,start,0,e.global_position)
        start=e.global_position
        strike(e,22,id)

const RIDERS := [
    "Ramones soundcheck cancelled. Nobody can count past four.",
    "Korn asked for a backwards R. Roadie reversed the entire van.",
    "Rammstein applied for a fire permit. The form caught fire.",
    "Dream Theater booked 13/8. Venue insists August has 31 days.",
    "Metallica want their snare back. Check the recycling bins.",
    "Cannibal Corpse requested finger food. Catering has resigned.",
    "Immortal refused the gig. The fog machine was set to warm.",
    "Black Sabbath started soundcheck yesterday. Still on note one.",
    "Mötley Crüe charged excess baggage for four tiny dots.",
    "DragonForce finished the encore before the doors opened.",
    "Korpiklaani drank the tavern dry. Even the mop is missing.",
    "Amon Amarth demand a refund. The venue has no fjord parking."
]
var rider_seen := false
func _physics_process(delta):
    if hero.hp<=0:
        return
    var pos: Vector2 = hero.global_position
    var moved := pos.distance_to(last_pos)
    last_pos=pos
    if not rider_seen and "time" in hero and hero.time>=66 and notice_time<=0:
        rider_seen = true
        var stop := Vault.P.stops().find(get_node("/root/Global").career.data.run.get("stage",""))
        if stop>=0:
            announce(RIDERS[stop])
            notice_time = 6.0
    notice_time=maxf(0,notice_time-delta)
    frost=maxf(0,frost-delta)
    grace=maxf(0,grace-delta)
    if hero.experience_level>=15 and 3 not in owned:
        unlock(3)
    if venue>=0: encounter()
    if not equipped.is_empty(): play_riffs(delta,pos,moved)
    if 0 in equipped:
        distance+=minf(moved,45.0)
        if distance>=45:
            distance-=45
            marks.append({"id":0,"pos":pos,"left":0.6})
    if 5 in equipped:
        still=still+delta if moved<0.01 else 0.0
        if still>=1.5:
            still=0
            discharge()
    if 3 in equipped:
        well-=delta
        if well<=0:
            well=7
            var near:=targets(pos,220,1)
            marks.append({"id":3,"pos":pos if near.is_empty() else near[0].global_position,"left":1.25})
    # Snapshot procs so kills from a nova cannot recurse through the same tick.
    var procs := pending
    pending=[]
    for id in procs:
        match id:
            10,17:
                var chosen=targets(pos,290,1)
                if not chosen.is_empty(): nova(id,chosen[0].global_position,66,65 if id==10 else 39)
                if id==17: get_node("/root/Global").add_gold(1)
            12:
                hero.heal(4)
                shields=mini(3,shields+1)
                burst(id,pos,40)
            16: nova(16,pos,87,45)
            1: nova(1,pos,126,12)
            2:
                if hero.hp<hero.maxhp:
                    hero.heal(3)
                    burst(2,pos,30)
                else:
                    nova(2,pos,108,34)
            4:
                var hit:=targets(pos,335,1)
                if not hit.is_empty():
                    burst(4,pos,0,hit[0].global_position)
                    strike(hit[0],55,4)
    for m in marks.duplicate():
        m.left-=delta
        if m.left<=0:
            nova(m.id,m.pos,52 if m.id==0 else 104,26 if m.id==0 else 48)
            marks.erase(m)
        elif m.id==3:
            for e in targets(m.pos,136,24):
                if not hero.ascensions.boss(e):
                    e.global_position=e.global_position.move_toward(m.pos,110*delta)
    for s in sparks:
        s.age+=delta
    while not sparks.is_empty() and sparks[0].age>=0.38:
        sparks.pop_front()
    queue_redraw()

func _draw():
    var pos: Vector2 = hero.global_position
    var t: float = hero.ascensions.clock
    if tape_active:
        draw_line(pos,tape,Color("c380ff99"),1.5,true)
        draw_arc(tape,16,t*2,t*2+5.4,32,Color("dd97ff"),3,true)
        draw_arc(tape,11,-t,-t+4.9,28,Color.WHITE,1.5,true)
    if 26 in equipped:
        for n in 3:
            var spirit=pos+Vector2.from_angle(orbit+n*TAU/3)*54
            draw_circle(spirit,7,Color("79ffbb66"))
            draw_circle(spirit,3.5,Color("d2ffed"))
            draw_arc(pos,54,orbit+n*TAU/3-0.48,orbit+n*TAU/3,12,Color("98ffb4aa"),2,true)
    if grace>0:
        draw_arc(pos,36,0,TAU,48,Color("ffedab"),2,true)
    for n in shields:
        var a:=t*2+n*TAU/shields
        draw_arc(pos,39,a,a+1.3,15,Color("ffe1ba"),4,true)
    for m in marks:
        var tint := Color(LIST[m.id][1])
        var radius := 104.0 if m.id==3 else 52.0
        draw_circle(m.pos,radius,Color(tint,0.12))
        for i in 3:
            var a := t*5+i*TAU/3
            draw_arc(m.pos,radius*minf(1,m.left+0.2),a,a+1.6,24,tint,2,true)
    for s in sparks:
        var u: float = s.age/0.38
        var c := Color(Color(LIST[s.id][1]),1-u)
        if s.end==null:
            draw_arc(s.pos,maxf(1,s.r*sqrt(u)),0,TAU,64,c,3,true)
            for j in 12:
                var v: Vector2 = Vector2.from_angle(TAU*j/12)*s.r
                draw_line(s.pos+v*u,s.pos+v*(u+0.13),c,2,true)
        elif s.id!=4:
            var last: Vector2 = s.pos
            for j in range(1,9):
                var pt: Vector2 = s.pos.lerp(s.end,j/8.0)
                if j<8:
                    pt.y+=sin(42*j+floor(t*28))*9
                draw_line(last,pt,c,4,true)
                draw_line(last,pt,Color(Color.WHITE,c.a),1,true)
                last=pt
        else:
            var p: Vector2 = s.pos.lerp(s.end,sqrt(u))
            draw_line(s.pos,p,c,3,true)
            draw_texture_rect(ART[4],Rect2(p-Vector2(22,22),Vector2(44,44)),false,Color(Color.WHITE,c.a))

var vow := false
var venue := -1
var tape := Vector2.ZERO
var tape_active := false
var delays := []
var timers := {}
var prior_level := 1
var ward := 0.0
var orbit := 0.0
var echo_lock := 0.0
var echo := []
var echo_wait := 0.0

func sync_new():
    if audition or save_path!="user://guitar_vault.cfg": return
    var profile=get_node("/root/Global").career
    for i in range(8,28):
        if i not in owned and LIST[i][0] in profile.data.guitars:
            owned.append(i)
            announce("Unlocked   /   "+LIST[i][0])

func encounter():
    var at := Vault.when(venue)
    if hero.time<at: return
    if hero.time>=at+30:
        venue=-1
        tape_active=false
        return
    if not tape_active:
        tape_active=true
        tape=hero.global_position+Vector2.from_angle(venue*2.4)*78
        announce("LOST TAPE   /   Touch the violet ring")
    elif hero.global_position.distance_to(tape)<22:
        var c=get_node("/root/Global").career
        if Vault.collect(c,Vault.P.stops()[venue]):
            announce("Lost tape recovered   /   %d of 12"%c.data.fragments.size())
            sync_new()
        else: announce("Tape not saved   /   Check career")
        venue=-1
        tape_active=false

func guarded():
    if 16 in equipped and 16 not in pending: pending.append(16)

func after(id:int,pos:Vector2,wait:float):
    if delays.size()<6:
        delays.append({"id":id,"pos":pos,"wait":wait})

func repeat_original(part:int,source:int):
    if 24 not in equipped or not echo.is_empty() or echo_lock>0: return
    if part not in [5,6,9,11,12,13,14,15,16,17]: return
    echo=[part,source]
    echo_wait=0.35
    echo_lock=3

func play_riffs(delta:float,pos:Vector2,moved:float):
    ward=maxf(0,ward-delta)
    echo_lock=maxf(0,echo_lock-delta)
    if not echo.is_empty():
        echo_wait-=delta
        if echo_wait<=0:
            var combat=hero.ascensions
            var pair=echo
            echo=[]
            if pair[1] in combat.active and combat.jobs.size()<=48 and not hero._weapon_disabled:
                combat.scan()
                combat.cast(pair[0],pair[1])
    for j in range(delays.size()-1,-1,-1):
        var d=delays[j]
        d.wait-=delta
        if d.wait<=0:
            delays.remove_at(j)
            nova(d.id,d.pos,62,52)
    for id in equipped:
        if id<8: continue
        if id==11 and hero.experience_level>prior_level:
            prior_level=hero.experience_level
            nova(11,pos,145,84)
        if id in [8,19]:
            counter[id]=counter.get(id,0.0)+minf(45,moved)
            var gap=80 if id==8 else 100
            if counter[id]<gap: continue
            counter[id]-=gap
            if id==8:
                for e in targets(pos,172,3):
                    burst(8,pos,0,e.global_position)
                    strike(e,35,8)
            else:
                for e in targets(pos,125,14):
                    if not hero.ascensions.boss(e): e.global_position=e.global_position.move_toward(pos,32)
                nova(19,pos,105,43)
        if id==26: orbit=fmod(orbit+delta*2,TAU)
        if id not in PERIOD: continue
        timers[id]=timers.get(id,0.0)-delta
        if timers[id]>0: continue
        if id==18 and moved<0.01: continue
        timers[id]=PERIOD[id]
        match id:
            9: nova(id,pos,111,26)
            13:
                var victims=targets(pos,256,1)
                if not victims.is_empty():
                    var victim=victims[0]
                    burst(id,pos,0,victim.global_position)
                    strike(victim,40,id)
                    strike(victim,40,id)
            14:
                var pack=targets(pos,350,96)
                if pack.is_empty(): continue
                var victim=pack[0]
                for foe in pack:
                    if hero.ascensions.boss(foe):
                        victim=foe
                        break
                burst(id,pos,0,victim.global_position)
                strike(victim,150 if hero.ascensions.boss(victim) else 50,id)
            15:
                for side in [-1,1]: nova(id,pos+Vector2(side*76,0),81,48)
            18: discharge(id)
            20:
                var pack=targets(pos,125,5)
                if not pack.is_empty():
                    hero.heal(pack.size()*2)
                    nova(id,pos,125,31)
            21:
                var pack=targets(pos,310,1)
                if pack.is_empty(): continue
                var aim=pack[0].global_position
                burst(id,aim,116)
                for e in targets(aim,116,24): strike(e,270 if hero.ascensions.boss(e) else 90,id)
            22:
                var pack=targets(pos,285,3)
                for n in 3:
                    if pack.is_empty(): break
                    var aim=pack[n%pack.size()].global_position
                    burst(id,aim+Vector2.UP*130,0,aim)
                    after(id,aim,0.1+n*0.17)
            23:
                if not targets(pos,131,1).is_empty():
                    hero.hp=maxi(1,hero.hp-3)
                    if hero.healthBar: hero.healthBar.value=hero.hp
                    nova(id,pos,131,92)
            26:
                for n in 3:
                    var origin=pos+Vector2.from_angle(orbit+n*TAU/3)*54
                    var pack=targets(origin,220,1)
                    if not pack.is_empty():
                        burst(id,origin,0,pack[0].global_position)
                        strike(pack[0],27,id)
            27:
                var power:int = 20+mini(hero.experience_level,50)*3 if vow else 28
                nova(27,pos,175 if vow else 90,power)
                if vow:
                    var pack=targets(pos,440,1)
                    if not pack.is_empty():
                        burst(id,pos,0,pack[0].global_position)
                        strike(pack[0],power*2,id)

const PERIOD := {9:6.0,13:2.0,14:4.0,15:5.0,18:3.0,20:5.0,21:8.0,22:6.0,23:4.0,26:1.2,27:1.0}

func _exit_tree():
    delays.clear()
    echo.clear()
    marks.clear()
    sparks.clear()
    pending.clear()
