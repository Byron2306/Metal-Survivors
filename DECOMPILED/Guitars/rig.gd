extends Node2D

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
]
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
    if cases == 2:
        unlock(6)
    if cases in [1,3]:
        slots += 1
        prompt = true

func equip(i: int) -> bool:
    if i<0 or i>=LIST.size() or i in equipped or equipped.size()>=slots:
        return false
    if i not in owned:
        if not OS.is_debug_build() or not menu.preview:
            return false
        get_node("/root/Global").practice()
        audition = true
    equipped.append(i)
    announce(LIST[i][0]+"   /   tuned up")
    return true

func slain():
    get_node("/root/Global").career.slain()
    kills += 1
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
    if 1 in equipped and frost<=0:
        frost = 10.0
        grace = 0.35
        pending.append(1)
        return true
    if shields>0:
        shields -= 1
        grace = 0.35
        burst(6,hero.global_position,64)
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
        if id==1 and e.has_method("_apply_status_effect"):
            e._apply_status_effect("freeze",0.3 if hero.ascensions.boss(e) else 2.0,{})
        if power>0:
            strike(e,power,id)

func discharge():
    var start: Vector2 = hero.global_position
    var seen := []
    for n in 6:
        var found := targets(start,230 if n==0 else 120,1,seen)
        if found.is_empty():
            break
        var e=found[0]
        seen.append(e)
        burst(5,start,0,e.global_position)
        start=e.global_position
        strike(e,22,5)

func _physics_process(delta):
    if hero.hp<=0:
        return
    var pos: Vector2 = hero.global_position
    var moved := pos.distance_to(last_pos)
    last_pos=pos
    notice_time=maxf(0,notice_time-delta)
    frost=maxf(0,frost-delta)
    grace=maxf(0,grace-delta)
    if hero.experience_level>=15 and 3 not in owned:
        unlock(3)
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
        elif s.id==5:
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
