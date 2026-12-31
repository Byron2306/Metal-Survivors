extends Node2D
const TEXT={
"axel":["Momentum","Kills cut cooldown by 2% each","8 stacks","12 stacks"],
"lucias":["Permafrost","Four hits freeze common foes","Three hits","Frozen kills shatter"],
"brutus":["Bloodlust","Below half HP gain 20% damage","+30% damage","+45% damage"],
"aiden":["Ascension","Level up to smite nearby foes","Stronger smite","Smite twice"],
"doug":["Weight of Eternity","Stand still 0.7s for +20% damage","+35% damage","+50% damage"],
"jesse":["Showmanship","Kills build crit until hurt","Up to +14% crit","Up to +20% crit"],
"malcolm":["Liquid Courage","Hurt grants 20% guard for 3s","Retaliate on hit","40% guard"],
"xavier":["Polyrhythm","Alternate hit sources for +12%","+22% damage","+32% damage"],
"stryker":["Overclock","Keep hitting to discharge","Chain lightning","Discharges slow foes"],
"kyle":["Breakdown","Return stored pain after 1s","Return triple","Return fivefold"],
"laurelei":["Berserker's Oath","Four close foes grant +20% damage","+30% damage","+45% damage"],
"artie":["Anarchy","Run 180 units to detonate","Run 140 units","Run 100 units"],
"seraphina":["Crescendo","Five Aria casts unleash a blast","Four casts","Three casts"]}
var h
var id="axel"
var tier=0
var speed=1.0
var power=1.0
var reach=1.0
var area=1.0
var delay=1.0
var duration=1.0
var regen=1.0
var xp=1.0
var clock=0.0
var stacks=0
var until=0.0
var travel=0.0
var last_pos=Vector2.ZERO
var last_key=""
var ready_at=0.0
var nearby=false
var pending=[]
var floats=[]
var crits=0
var bursts=0
var rolls=0
var next_label=0.0
func setup(hero,member,lv):
    h=hero
    id=member if member in TEXT else "axel"
    tier=int(lv>=5)+int(lv>=10)
    process_mode=Node.PROCESS_MODE_PAUSABLE
    z_index=90
    last_pos=h.global_position
    var life=1.0
    match id:
        "axel":speed=1.1; delay=0.85; life=0.85
        "lucias":area=1.2; duration=1.15; speed=0.9
        "brutus":power=1.25; speed=0.9; reach=0.9
        "aiden":xp=1.2; speed=1.1; power=0.85
        "doug":power=1.2; life=1.15; delay=1.25
        "jesse":reach=1.3; speed=1.1
        "malcolm":regen=1.5; duration=1.1; power=0.9
        "xavier":area=1.25; duration=1.15; delay=1.15
        "stryker":h.armor+=3; power=1.1; speed=0.85
        "laurelei":speed=1.2; power=1.1; regen=0.8; life=0.9
        "kyle":h.gold_multiplier*=1.25; reach=1.15; xp=0.85
        "artie":delay=0.8; speed=1.1; area=0.8; power=0.9
        "seraphina":area=1.12; duration=1.1; life=0.95
    h.movement_speed*=speed
    h.damage_multiplier*=power
    h.spell_size=(1+h.spell_size)*area-1
    h.spell_cooldown=1-(1-h.spell_cooldown)*delay
    h.xp_multiplier*=xp
    h.effect_duration_multiplier*=duration
    h.hp_regen_per_sec*=regen
    h.pickup_radius_bonus=(h.base_grab_radius+h.pickup_radius_bonus)*reach-h.base_grab_radius
    h.maxhp=maxi(1,roundi(h.maxhp*life))
    h.hp=mini(h.maxhp,roundi(h.hp*life))
func bonus():
    if id=="jesse":return stacks*0.01
    return 0.0
func tempo():
    return 1.0-stacks*0.02 if id=="axel" else 1.0
func slain(e):
    if id=="axel":
        stacks=mini([5,8,12][tier],stacks+1)
        until=clock+2
        h.refresh_momentum()
        if stacks==[5,8,12][tier]:cue()
    if id=="jesse":
        stacks=mini([8,14,20][tier],stacks+1)
        if stacks==[8,14,20][tier]:cue()
    if id=="lucias" and tier==2 and "_status_effects" in e and e._status_effects.has("freeze") and clock>=ready_at:
        ready_at=clock+0.25
        pulse(28,80,e.global_position)
func incoming(amount):
    if id=="jesse":stacks=0
    if id=="malcolm":
        if clock<until:amount=maxi(1,roundi(amount*(0.6 if tier==2 else 0.8)))
        if not tier:cue()
        until=clock+3
        if tier and clock>=ready_at:
            ready_at=clock+1
            pulse(36,100,h.global_position)
    if id=="kyle":
        if stacks==0:until=clock+1
        stacks+=amount
    return amount
func levelled():
    if id=="aiden":
        pulse(65 if tier else 40,160,h.global_position)
        if tier==2:pulse(65,160,h.global_position,0.28)
func cast():
    if id!="seraphina":return
    stacks+=1
    if stacks>=5-tier:
        stacks=0
        pulse(60,170,h.global_position)
func pulse(amount,r,pos,wait=0.0):
    if pending.size()<6:pending.append([clock+wait,amount,r,pos])
func burst(job):
    bursts+=1
    var pos=job[3]
    var radius=job[2]*(1+h.spell_size)
    if h.get("ascensions") and h.ascensions.has_method("flash"):
        h.ascensions.flash(10,pos,radius,Color.GOLD,0.33)
    show_hit(TEXT[id][0],pos)
    var count=0
    for e in get_tree().get_nodes_in_group("enemy"):
        if not valid(e) or pos.distance_squared_to(e.global_position)>radius*radius:continue
        if id=="stryker" and tier==2 and ordinary(e):e.set_meta("overclock_until",clock+2)
        if id=="stryker" and tier and h.get("ascensions"):
            h.ascensions.flash(9,pos,4,Color.SKY_BLUE,0.3,e.global_position,"bolt",9)
        e._on_hurt_box_hurt(maxi(1,roundi(job[1]*h.damage_multiplier)),Vector2.ZERO,0.0,TEXT[id][0])
        count+=1
        if count>=(10 if id=="stryker" and tier else 6):break
func valid(e):
    return is_instance_valid(e) and not e.is_queued_for_deletion() and e.has_method("_on_hurt_box_hurt") and e.get("hp")!=null and e.hp>0 and not e.get("_is_charmed")
func ordinary(e):
    return "_status_effects" in e and not e.has_meta("case_gate") and "boss_resource_paths" in e and e.scene_file_path not in e.boss_resource_paths
func _process(dt):
    if not h:return
    clock+=dt
    var dist=h.global_position.distance_to(last_pos)
    last_pos=h.global_position
    match id:
        "artie":
            travel+=minf(dist,h.movement_speed*dt*1.6)
            if travel>=180-40*tier:
                travel=0
                pulse(45,100,last_pos)
        "doug":
            if dist>0.01:until=clock+0.7
        "axel","stryker":
            if stacks and clock>=until:
                stacks=0
                if id=="axel":h.refresh_momentum()
        "kyle":
            if stacks and clock>=until:
                pulse(10+stacks*[2,3,5][tier],135,last_pos)
                stacks=0
        "laurelei":
            if clock>=ready_at:
                ready_at=clock+0.25
                var n=0
                for e in get_tree().get_nodes_in_group("enemy"):
                    if valid(e) and last_pos.distance_squared_to(e.global_position)<10000:n+=1
                    if n>=4:break
                nearby=n>=4
    for i in range(pending.size()-1,-1,-1):
        if clock>=pending[i][0]:burst(pending.pop_at(i))
    if floats.size():
        while floats.size() and floats[0][0]+0.52<clock:floats.pop_front()
        queue_redraw()
static func strike(node,e,value,key,eligible):
    var actor=node.get_tree().get_first_node_in_group("player")
    if actor and actor.get("soul"):return actor.soul.hit(e,value,key,eligible)
    return roundi(value)
func hit(e,value,key,eligible):
    var mult=1.0
    match id:
        "lucias":
            if ordinary(e) and clock>=e.get_meta("frost_next",0.0):
                var n=int(e.get_meta("frost_count",0))+1
                if n>=(3 if tier else 4):
                    n=0
                    e.set_meta("frost_next",clock+2.6)
                    cue()
                    e._apply_status_effect("freeze",0.85*h.effect_duration_multiplier,{})
                e.set_meta("frost_count",n)
        "brutus":
            if h.hp*2<h.maxhp:mult=[1.2,1.3,1.45][tier]
        "doug":
            if clock>=until and clock>=0.7:mult=[1.2,1.35,1.5][tier]
        "xavier":
            if last_key!="" and key!=last_key:mult=[1.12,1.22,1.32][tier]
            last_key=key
        "stryker":
            if clock>=ready_at:
                stacks+=1
                until=clock+1.5
                if stacks>=12:
                    stacks=0
                    ready_at=clock+1.2
                    pulse(42 if tier else 25,155 if tier else 80,h.global_position)
        "laurelei":
            if nearby:mult=[1.2,1.3,1.45][tier]
    if mult>1:cue()
    if eligible:
        rolls+=1
        if randf()<h.get_effective_crit_chance():
            crits+=1
            mult*=h.get_effective_crit_damage_multiplier()
            if clock>=next_label:
                next_label=clock+0.07
                show_hit("CRIT "+str(roundi(value*mult)),e.global_position)
    return maxi(1,roundi(value*mult))
func show_hit(msg,pos):
    if floats.size()>=8:floats.pop_front()
    floats.append([clock,msg,pos])
    queue_redraw()
func _draw():
    for f in floats:
        var age=(clock-f[0])/0.52
        var p=to_local(f[2])+Vector2(-55,-30-20*age)
        var col=Color(1,0.83,0.29,clampf(3-3*age,0,1))
        draw_string_outline(ThemeDB.fallback_font,p,f[1],HORIZONTAL_ALIGNMENT_CENTER,110,11,3,Color(0.1,0,0,col.a))
        draw_string(ThemeDB.fallback_font,p,f[1],HORIZONTAL_ALIGNMENT_CENTER,110,11,col)
var xp_carry=0
func earned(neutral):
    if xp==1.0:return neutral
    var units=neutral*roundi(xp*100)+xp_carry
    xp_carry=units%100
    return floori(units/100.0)
var cue_at=0.0
func cue():
    if clock>=cue_at:
        cue_at=clock+3
        show_hit(TEXT[id][0],h.global_position+Vector2(0,-19))
