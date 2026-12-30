extends Node2D
# One pausable arena attack per spawner. No projectiles, timers or collision bodies.
const P = preload("res://Career/progression.gd")
const D = preload("res://Career/difficulty.gd")
const MAX_MARKS := 5
const FLASH := 0.24
const COLORS := ["b9fb42","ff575e","ffb641","38eaff","9dff70","ff5479","78c5ff","ffa642","ff77ce","fff272","68ffa0","94daff","ffd588"]
var hero
var mode := 0
var genre := 0
var clock := 0
var boss
var boss_hp := 1.0
var final := false
var phase := 0
var elite
var wait := 0.0
var count := 0
var marks := []
var age := 0.0
var warning := 1.0
var echoes := 0
var struck := false
var hits := 0
var tint := Color.WHITE
var anchor := Vector2.ZERO

func setup(player,stage:String,tier:int):
    hero = player
    mode = tier
    genre = P.stops().find(stage)
    process_mode = Node.PROCESS_MODE_PAUSABLE
    z_index = 13
    top_level = true
    global_position = Vector2.ZERO
    wait = 28.0 if mode==1 else 19.0
    tint = Color(COLORS[genre])
    if mode==2:
        tint = tint.lerp(Color("ff5252"),0.28)

func encounter(enemy,ending:bool):
    if ending:
        final = true
        boss = enemy
        boss_hp = maxf(1.0,enemy.hp)
        phase = 1
        marks.clear()
        echoes = 0
        queue_redraw()
        wait = 2.0
    else:
        elite = enemy
        wait = minf(wait,2.5)

func advance_phase(ratio:float):
    var next := 1
    if mode==1:
        next += int(ratio<=0.72)+int(ratio<=0.38)
    else:
        next += int(ratio<=0.82)+int(ratio<=0.55)+int(ratio<=0.25)
    if next>phase:
        phase = next
        wait = minf(wait,1.4)

func interval() -> float:
    if final:
        return (7.4 if mode==1 else 6.6)-0.85*(phase-1)
    if is_instance_valid(elite):
        return 7.0 if mode==1 else 5.0
    return (17.0 if mode==1 else 11.5)-clampf(clock/1180.0,0.0,1.0)*4.0

func stripe(pos:Vector2,angle:float,width:float):
    var axis := Vector2.from_angle(angle)*440.0
    marks.append([pos-axis,pos+axis,width,0.0])

func disk(pos:Vector2,radius:float,inner:=0.0):
    marks.append([pos,pos,radius,inner])

func pattern(pos:Vector2,offset:float,heavy:bool):
    marks.clear()
    var u := Vector2.from_angle(offset)
    var v := u.orthogonal()
    match genre:
        0: # Punk
            stripe(pos,offset,10)
            stripe(pos+v*68,offset,10)
            if heavy: stripe(pos-v*68,offset,10)
        1: # Nu
            stripe(pos,offset+0.56,8)
            stripe(pos,offset-0.56,8)
            if heavy: disk(pos,96,76)
        2: # Industrial
            for n in [-1,0,1]:
                stripe(pos+v*74*n,offset,8)
            if heavy: stripe(pos,offset+PI/2,8)
        3: # Prog
            for n in (3 if heavy else 2):
                stripe(pos,offset+n*PI/3.0,6)
        4: # Thrash
            stripe(pos,offset-0.8,13)
            disk(pos+u*72,22)
            if heavy: disk(pos-u*72,22)
        5: # Death
            disk(pos,23)
            for n in (4 if heavy else 3):
                disk(pos+u.rotated(n*PI/2)*76,21)
        6: # Black
            stripe(pos,offset,9)
            stripe(pos,offset+PI/2,9)
            if heavy: disk(pos,78,61)
        7: # Doom
            disk(pos,26)
            disk(pos,104,72)
            if heavy: disk(pos,172,146)
        8: # Glam
            disk(pos,21)
            disk(pos+u*58+v*30,24)
            disk(pos-u*58+v*30,24)
            if heavy: disk(pos-v*66,27)
        9: # Power
            stripe(pos,offset+PI/2,11)
            disk(pos+u*66,25)
            disk(pos-u*66,25)
            if heavy: stripe(pos+u*115,offset+PI/2,10)
        10: # Folk
            disk(pos,94,62)
            stripe(pos,offset,11)
            if heavy: disk(pos,153,136)
        12:
            for j in [-1,0,1]: stripe(pos+v*j*74,offset,9)
            if heavy:
                disk(pos+u*82,28)
                disk(pos-u*82,28)
        11: # Viking
            stripe(pos,offset+PI/2,12)
            for sign_value in [-1,1]:
                disk(pos+u*56*sign_value,46,30)
            if heavy: stripe(pos,offset,7)
    assert(marks.size()<=MAX_MARKS)

func prepare(echo:=false):
    if not echo:
        count += 1
        anchor = hero.global_position
        echoes = int(mode==2 and (final or is_instance_valid(elite) or count%2==0))
    var angle := (count-1)*0.51
    if final and is_instance_valid(boss):
        angle += anchor.angle_to_point(boss.global_position)
    # An echo rotates around the original warning, leaving room to retreat.
    var heavy := phase>=2 or (mode==2 and (count%2==0 or echo))
    pattern(anchor,angle+(1.17 if echo else 0.0),heavy)
    warning = (1.45 if mode==1 else 1.23)-0.07*maxi(phase-1,0)
    age = 0.0
    struck = false
    queue_redraw()

func contains_point(pos:Vector2) -> bool:
    for m in marks:
        var dist:float
        if m[0]==m[1]:
            dist = pos.distance_to(m[0])
        else:
            var axis:Vector2 = m[1]-m[0]
            var t := (pos-Vector2(m[0])).dot(axis)/axis.length_squared()
            if t<0 or t>1:
                continue
            dist = pos.distance_to(m[0]+axis*t)
        if dist>=m[3] and dist<=m[2]:
            return true
    return false

func _physics_process(delta):
    if not is_instance_valid(hero) or hero.hp<=0 or (final and (not is_instance_valid(boss) or boss.is_queued_for_deletion() or boss.hp<=0)):
        marks.clear()
        hide()
        set_physics_process(false)
        return
    if final:
        advance_phase(float(boss.hp)/boss_hp)
    if marks.is_empty():
        wait -= delta
        if wait<=0:
            prepare()
        return
    age += delta
    if not struck and age>=warning:
        struck = true
        if contains_point(hero.global_position):
            hits += 1
            var damage := (8 if mode==1 else 12)+phase*2+mini(4,floori(clock/240.0))
            hero._on_hurt_box_hurt(damage,Vector2.ZERO,0.0)
    if age>=warning+FLASH:
        if echoes>0:
            echoes -= 1
            prepare(true)
        else:
            marks.clear()
            wait = interval()
    queue_redraw()

func _draw():
    if marks.is_empty():
        return
    var charge := clampf(age/warning,0,1)
    var edge := Color.WHITE if struck else tint.lerp(Color.WHITE,charge*0.45)
    var fill := Color(tint,0.72 if struck else 0.12+0.19*charge)
    for m in marks:
        var a:Vector2 = m[0]
        var b:Vector2 = m[1]
        var radius:float = m[2]
        var inner:float = m[3]
        if a==b:
            if inner>0:
                draw_arc(a,(radius+inner)*0.5,0,TAU,64,fill,radius-inner,true)
                draw_arc(a,inner,0,TAU,64,edge,1.5,true)
            else:
                draw_circle(a,radius,fill)
            draw_arc(a,radius,0,TAU,64,edge,1.5,true)
            draw_arc(a,radius-2,-PI/2,TAU*charge-PI/2,48,Color.WHITE,2.0,true)
        else:
            var normal := a.direction_to(b).orthogonal()*radius
            draw_line(a,b,fill,radius*2)
            for side in [-1,1]:
                draw_line(a+normal*side,b+normal*side,edge,1.5,true)
            draw_line(a,b,Color(edge,0.85),maxf(1.0,charge*3.0),true)
    draw_arc(anchor,15,-PI/2,TAU*charge-PI/2,32,Color.WHITE,2.5,true)
