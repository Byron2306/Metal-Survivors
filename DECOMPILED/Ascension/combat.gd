extends Node2D

const Book = preload("res://Ascension/catalog.gd")
const MAX_FX = 72
var hero
var active := []
var spent := {}
var cooldowns := {}
var fx := []
var _dirty := false
var jobs := []
var sprites := []
var clock := 0.0
var souls_until := 0.0
var souls := 0.0
var drains := 0.0
var allies := []
var spills := []
var fields := []
var enemies := []
var stats := {}
var cabinet: Node2D

func _ready():
    hero = get_parent()
    top_level = true
    global_position = Vector2.ZERO
    z_index = 12
    process_mode = Node.PROCESS_MODE_PAUSABLE
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    for i in 27:
        sprites.append(Book.icon(i))

func ascend(id: int) -> bool:
    if id not in Book.eligible(hero.collected_upgrades,active,spent):
        return false
    var keep: int = id
    if id < 19:
        var base = Book.ROWS[id][0]
        spent[base] = true
        hero.retire_weapon(base)
        if base == "ampwave":
            # Retiring the timers alone leaves previously placed amps alive.
            for amp in get_tree().get_nodes_in_group("live_amp_waves"):
                if amp.player == hero:
                    amp.hide()
                    amp.get_node("DamageTimer").stop()
                    amp.queue_free()
            cabinet = preload("res://Ascension/decibel.gd").new()
            add_child(cabinet)
    else:
        var pair = Book.UNIONS[id-19]
        keep = pair[0]
        active.erase(keep)
        active.erase(pair[1])
        cooldowns.erase(keep)
        cooldowns.erase(pair[1])
        jobs = jobs.filter(func(j): return j.source not in [keep,pair[1]])
    active.append(id)
    for slot in hero.collectedWeapons.get_children():
        var base = hero._base_name(str(slot.get("upgrade")))
        if base == Book.ROWS[keep][0]:
            slot.texture_node.texture = sprites[id]
            slot.tooltip_text = Book.title(id)
        elif id >= 19 and base == Book.ROWS[Book.UNIONS[id-19][1]][0]:
            hero.collectedWeapons.remove_child(slot)
            slot.queue_free()
    return true

func union_count() -> int:
    return spent.size() - active.size()

func valid(e) -> bool:
    return is_instance_valid(e) and not e.is_queued_for_deletion() and e is Node2D and e.has_method("_on_hurt_box_hurt") and not e.get("_is_charmed")

func boss(e) -> bool:
    return e.has_meta("case_gate") or e.is_in_group("boss") or ("boss_resource_paths" in e and e.scene_file_path in e.boss_resource_paths)

func scan():
    enemies.clear()
    var rect = get_viewport_rect()
    for e in get_tree().get_nodes_in_group("enemy"):
        if valid(e) and rect.has_point(e.get_global_transform_with_canvas().origin):
            enemies.append(e)

func nearest(at: Vector2, skip: Array = []):
    var best = null
    var d := INF
    for e in enemies:
        if valid(e) and e not in skip:
            var r = at.distance_squared_to(e.global_position)
            if r < d:
                best = e
                d = r
    return best

func _physics_process(delta):
    clock += delta
    if active.is_empty():
        return
    var due := false
    for id in active:
        var parts = [id] if id < 19 else Book.UNIONS[id-19].slice(0,2)
        for part in parts:
            cooldowns[part] = cooldowns.get(part,0.0) - delta
            if cooldowns[part] <= 0:
                due = true
    if not jobs.is_empty() and jobs[0].at <= clock:
        due = true
    if not due:
        return
    scan()
    fields = fields.filter(func(f): return f.until > clock)
    spills = spills.filter(func(s): return s.until > clock)
    allies = allies.filter(func(e): return is_instance_valid(e) and e.get("_is_charmed"))
    for id in active:
        var parts = [id] if id < 19 else Book.UNIONS[id-19].slice(0,2)
        for part in parts:
            if cooldowns[part] > 0:
                continue
            var row = Book.ROWS[part]
            if enemies.is_empty() or (hero._weapon_disabled and hero._disabled_weapon_key == row[0]):
                cooldowns[part] = 0.15
                continue
            var cd = 1.0 if part == 0 else clampf(1.0-hero.spell_cooldown,0.4,1.0)
            cooldowns[part] = row[3]*cd
            cast(part,id)
    while not jobs.is_empty() and jobs[0].at <= clock:
        execute(jobs.pop_front())

func schedule(delay: float, source: int, part: int, pos: Vector2, radius: float, damage: int, kind := "hit", end := Vector2.ZERO):
    jobs.append({"at":clock+delay,"source":source,"part":part,"pos":pos,"radius":radius,"damage":damage,"kind":kind,"end":end})

func cast(part: int, source: int):
    var origin: Vector2 = hero.global_position
    var target = nearest(origin)
    if not target:
        return
    var aim: Vector2 = target.global_position
    var dir := origin.direction_to(aim)
    if dir == Vector2.ZERO:
        dir = Vector2.RIGHT
    var tint = Color.hex((Book.ROWS[part][4]<<8)|255)
    var count := clampi(hero.additional_attacks,0,2)
    var duration := clampf(hero.effect_duration_multiplier,1.0,1.8)
    match part:
        0:
            var burst = preload("res://Utility/facemelt_overlay.tscn").instantiate()
            add_child(burst)
            burst.trigger(hero,4,true)
            var harvested := 0
            for e in enemies:
                if not valid(e):
                    continue
                if boss(e):
                    e._on_hurt_box_hurt(maxi(1,int(e.hp*0.25)),Vector2.ZERO,0.0,Book.title(source))
                else:
                    if harvested < 18:
                        flash(-1,e.global_position,4,tint,0.55,origin,"fly")
                    if e.has_method("kill_by_facemelt"):
                        e.kill_by_facemelt(true)
                    else:
                        e._on_hurt_box_hurt(e.hp,Vector2.ZERO,0.0,Book.title(source))
                    harvested += 1
            souls = minf(0.3,harvested*0.015)
            souls_until = clock+6.0
            if harvested:
                hero.heal(mini(harvested,ceili(hero.maxhp*0.2)))
            flash(-1,origin,175,tint,1.2)
            for n in 6:
                schedule(n+0.5,source,part,origin,90,8,"fire")
        1:
            var prev := aim
            for n in 5:
                var mark := aim + Vector2.from_angle(n*TAU/5)*44
                schedule(n*0.14,source,part,mark,54,14,["fire","freeze","bolt","hit","blast"][n],prev)
                prev = mark
        2:
            schedule(0,source,part,origin,90,12,"riot")
        3:
            var ticks := roundi(6*duration)
            for n in ticks:
                schedule(n*0.25,source,part,aim,106,8,"pull")
            schedule(ticks*0.25,source,part,aim,72,60,"blast")
        4:
            flash(source,origin,12,tint,0.28,aim,"fly")
            schedule(0.28,source,part,aim,63,50,"spill")
            for n in 3:
                schedule(0.7+n*0.45,source,part,aim,60,6,"foam")
        5:
            for side in [-1,1]:
                var edge := aim+Vector2(140*side,0)
                flash(source,edge,20,tint,0.48,aim,"fly")
                schedule(0.48,source,part,edge,45,55,"line",aim)
        6:
            var end := origin+dir*320
            schedule(0,source,part,origin,34,100,"line",end)
            schedule(0.36,source,part,origin,24,30,"line",end)
        7:
            schedule(0,source,part,origin,84,9,"drain")
        8:
            flash(source,origin,13,tint,0.26,aim,"fly")
            schedule(0.26,source,part,origin,24,24,"line",aim)
            for n in roundi(3*duration):
                schedule(0.27+n*0.38,source,part,aim,44,8,"fire")
        9:
            var chain := []
            var start := origin
            if not spills.is_empty() or not fields.is_empty():
                schedule(0,source,part,aim,36,0,"bolt",origin)
            for n in 6+count:
                var e = nearest(start,chain)
                if not e or (n > 0 and start.distance_to(e.global_position) > 145):
                    break
                chain.append(e)
                flash(-1,start,4,tint,0.22,e.global_position,"bolt")
                hit(e,32 if chain.size()==1 else 18,source,"bolt")
                start = e.global_position
        10:
            schedule(0,source,part,aim,82,65,"blast")
            for n in roundi(5*duration):
                schedule(0.4+n*0.42,source,part,aim,68,6,"toxic")
        11:
            for n in 3:
                schedule(n*0.24,source,part,aim+dir.orthogonal()*32*(n-1),44,32)
        12,15:
            var rays := (6 if part == 12 else 12)+count
            # A second focused pair keeps radial weapons useful against lone targets.
            if enemies.size()==1:
                for n in 2:
                    schedule(0.3+0.1*n,source,part,origin,10,13 if part==12 else 8,"ray",origin+dir*180)
            for n in rays:
                var end := origin + dir.rotated(n*TAU/rays)*180
                schedule(n*0.024,source,part,origin,10,26 if part==12 else 13,"ray",end)
        13:
            schedule(0,source,part,origin,62,12,"spikes")
        14:
            schedule(0,source,part,aim,76,15,"freeze")
            schedule(0.9,source,part,aim,76,35,"shatter")
        16:
            for n in 3:
                schedule(n*0.12,source,part,origin,22,27,"line",origin+dir.rotated((n-1)*0.24)*360)
        17:
            for n in 3:
                schedule(n*0.23,source,part,origin,100+n*30,40,"blast")
        18:
            for n in 4:
                var pos := aim + Vector2.from_angle(n*PI/2)*35
                flash(source,pos-Vector2(0,80),10,tint,0.3,pos,"fly")
                schedule(0.3,source,part,pos,37,18)
            for n in 5:
                schedule(0.6+n*0.62,source,part,aim,45,12,"ghost")
    jobs.sort_custom(func(a,b): return a.at < b.at)

func execute(j):
    var center: Vector2 = j.pos
    var radius: float = j.radius * clampf(1.0+hero.spell_size,1.0,1.6)
    var tint := Color.hex((Book.ROWS[j.part][4]<<8)|255)
    if j.kind == "ghost":
        if spent.has("pentagram") and hero.hp < hero.maxhp and clock>=drains:
            drains = clock+1
            hero.heal(1)
        var victim = nearest(center)
        if not victim:
            return
        center = victim.global_position
    if j.kind=="pull" and spent.has("tornado"):
        j.damage += 3
        tint = Color.ORANGE_RED
    if j.kind == "spill":
        spills.append({"pos":center,"until":clock+4.0})
    if j.kind in ["freeze","toxic"]:
        if not fields.any(func(f): return f.kind==j.kind and f.pos==center):
            fields.append({"kind":j.kind,"pos":center,"radius":radius,"until":clock+1.25})
    if j.kind in ["pull","fire","bolt"]:
        # Consume a field once. Reaction damage cannot recursively spawn reactions.
        for area in fields.duplicate():
            if center.distance_to(area.pos)>radius+area.radius:
                continue
            if (area.kind=="toxic" and j.kind=="fire") or (area.kind=="freeze" and j.kind in ["pull","bolt"]):
                fields.erase(area)
                flash(-1,area.pos,96,Color.AQUA if area.kind=="freeze" else Color.YELLOW,0.5)
                for e in enemies:
                    if valid(e) and area.pos.distance_to(e.global_position)<96:
                        hit(e,18,j.source,"reaction")
                        if j.kind=="pull" and not boss(e) and e.has_method("_apply_status_effect"):
                            e._apply_status_effect("freeze",0.65,{})
    if j.kind in ["fire","bolt"]:
        for s in spills.duplicate():
            if center.distance_to(s.pos) <= radius+60:
                spills.erase(s)
                flash(4,s.pos,90,Color.ORANGE,0.5)
                for e in enemies:
                    if valid(e) and s.pos.distance_to(e.global_position)<90:
                        hit(e,48,j.source,"ignite")
    var line: bool = j.kind in ["line","ray"]
    if j.part == 17 and is_instance_valid(cabinet):
        cabinet.pulse(center, radius, j.source == 25)
    else:
        flash(j.source,center,radius,tint,0.32,j.end,j.kind)
    if j.damage==0:
        return
    var touched := false
    for e in enemies:
        if not valid(e):
            continue
        var point := center
        if line and center != j.end:
            point = Geometry2D.get_closest_point_to_segment(e.global_position,center,j.end)
        if point.distance_squared_to(e.global_position) > radius*radius:
            continue
        if j.part==17 and spent.has("metalSpike"):
            hit(e,6,j.source,"resonance")
        if j.kind=="pull" and not boss(e):
            e.global_position = e.global_position.move_toward(center,15)
        if j.kind=="riot" and not boss(e) and allies.size()<25 and randf()<0.075 and e.has_method("_apply_status_effect"):
            e._apply_status_effect("charm",9.0,{"damage":14})
            allies.append(e)
            continue
        if j.kind=="freeze" and e.has_method("_apply_status_effect"):
            e._apply_status_effect("freeze",0.3 if boss(e) else 1.1,{})
        hit(e,j.damage,j.source,j.kind)
        touched = true
    if touched and j.kind=="drain" and clock >= drains:
        drains = clock+1.0
        hero.heal(1)

func hit(e, amount: int, source: int, kind: String):
    var mult: float = hero.damage_multiplier * (1.18 if source>=19 else 1.0)
    if kind=="ghost" and spent.has("rebellion"):
        mult *= 1.35
    if clock < souls_until:
        mult *= 1.0+souls
    if randf() < hero.get_effective_crit_chance():
        mult *= hero.get_effective_crit_damage_multiplier()
    if kind in ["line","hit","spikes"] and "_status_effects" in e and e._status_effects.has("freeze"):
        mult *= 1.5
    var damage := maxi(1,roundi(amount*mult))
    var before := int(e.hp)
    e._on_hurt_box_hurt(damage,Vector2.ZERO,0.0,Book.title(source))
    stats[source] = stats.get(source,0)+clampi(before-int(e.hp),0,before)

# Bounded cosmetic records. Damage never depends on the draw budget.
func flash(id:int, at:Vector2, radius:float, color:Color, life:float, end:=Vector2.ZERO, kind:="hit"):
    if fx.size()>=MAX_FX:
        fx.pop_front()
    fx.append({"id":id,"pos":at,"r":radius,"color":color,"life":life,"start":clock,"end":end,"kind":kind})

func _process(_delta):
    if fx.is_empty() and spills.is_empty() and fields.is_empty() and not _dirty:
        return
    fx = fx.filter(func(f): return clock < f.start+f.life)
    _dirty = not fx.is_empty() or not spills.is_empty() or not fields.is_empty()
    queue_redraw()

func _draw():
    for puddle in spills:
        draw_circle(puddle.pos,60,Color(1,0.48,0.04,0.17))
        draw_arc(puddle.pos,60,0,TAU,24,Color(1,0.77,0.15,0.55),1)
    for field in fields:
        var shade = Color.LIME_GREEN if field.kind=="toxic" else Color.SKY_BLUE
        draw_circle(field.pos,field.radius,Color(shade,0.12))
    for f in fx:
        var t := clampf((clock-f.start)/f.life,0,1)
        var at: Vector2 = f.pos
        var col := Color(f.color,1.0-t)
        var r: float = f.r*(0.35+0.65*t)
        match f.kind:
            "line","ray","fly":
                var tip: Vector2 = f.end
                if f.kind!="line":
                    tip = at.lerp(f.end,t)
                draw_line(at.lerp(tip,0.65*t),tip,col,3)
                at = tip if f.kind!="line" else at.lerp(tip,0.5)
            "bolt":
                var prev := at
                for n in range(1,9):
                    var pt := at.lerp(f.end,n/8.0)
                    if n<8:
                        pt.y += sin(n*45.0+floor(clock*30))*7
                    draw_line(prev,pt,col,2)
                    prev = pt
            "pull":
                draw_circle(at,r*0.34,Color(0.03,0.01,0.08,col.a))
                for n in 3:
                    var angle: float = n*TAU/3+clock*7
                    draw_arc(at,f.r-r*0.8,angle,angle+1.7,16,col,2)
            "drain","spikes":
                for n in 5:
                    var angle := clock*2+n*TAU/5
                    draw_line(at+Vector2.from_angle(angle)*f.r,at+Vector2.from_angle(angle+2*TAU/5)*f.r,col,2)
            _:
                draw_arc(at,r,0,TAU,32,col,2)
                draw_circle(at,r,Color(col,col.a*0.09))
        for n in 8:
            var d := Vector2.from_angle(n*TAU/8+f.start)
            var dot := at + d*r*(0.6+0.4*sin(n*42.0))
            if f.kind in ["fire","toxic"]:
                dot.y -= t*25
            draw_rect(Rect2(dot.round(),Vector2(3,3)),col)
        if f.id >= 0:
            var size := 26.0
            if f.id in [0,20]:
                size = 88.0
            elif f.kind=="ray":
                size = 12.0
            draw_texture_rect(sprites[f.id],Rect2(at-Vector2.ONE*size/2,Vector2.ONE*size),false,Color(1,1,1,col.a))
