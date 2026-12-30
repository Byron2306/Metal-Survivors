extends CharacterBody2D

const SHEETS := [
    "Enemy/punk18.png","nu18.png","ChatGPT Image Jan 12, 2026, 11_00_58 PM (1).png",
    "prog18 (1).png","thrash18 (1).png","death18 (1).png","black18 (1).png",
    "doom18 (1) (1).png","glam18.png","power18 (1).png","folk18 (1).png","Enemy/viking18.png"
]
const Tour = preload("res://Career/tour.gd")
const MASK = preload("res://Finale/silence.webp")
signal remove_from_array(object)
signal fallen(actor)
signal movement(n)
var hp := 1
var maximum := 1
var index := -1
var phase := 0
var _is_charmed := false
var knockback := Vector2.ZERO
var guard := 0.0
var flash := 0.0
var enemy_damage := 5
var _status_effects := {}
var age := 0.0
var sprite:Sprite2D
var tint := Color.WHITE
var radius := 9.0
var contacts := {}

func configure(i:int,life:int):
    index=i
    hp=life
    maximum=life
    collision_layer=2
    collision_mask=0
    add_to_group("enemy")
    if i>=0:
        enemy_damage=9
        set_meta("case_gate",i)
        add_to_group("boss")
        radius=42 if i==12 else 32
        sprite=Sprite2D.new()
        add_child(sprite)
        sprite.name="Sprite2D"
        sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
        if i==12:
            sprite.texture=MASK
            phase=1
            guard=1.6
        else:
            likeness(i)
        var extent = sprite.texture.get_size()/Vector2(sprite.hframes,sprite.vframes)
        sprite.scale=Vector2.ONE*(174.0 if i==12 else 116.0)/maxf(extent.x,extent.y)
    var body := CollisionShape2D.new()
    body.shape=CircleShape2D.new()
    body.shape.radius=radius
    add_child(body)
    var hurt := Area2D.new()
    hurt.name="HurtBox"
    hurt.collision_layer=0
    hurt.collision_mask=4
    hurt.add_child(body.duplicate())
    hurt.area_entered.connect(hit)
    hurt.area_exited.connect(func(a): contacts.erase(a))
    add_child(hurt)

# Read only the art. The Tour bosses' victory and cutscene scripts must never run here.
func likeness(i):
    var path="res://Textures/"+SHEETS[i]
    if not ResourceLoader.exists(path):
        sprite.texture=Tour.cover(i)
        return
    sprite.texture=load(path)
    sprite.hframes=2 if i in [0,4,9,10] else 3
    sprite.vframes=5-sprite.hframes

func hit(a):
    if hp<=0 or not a.is_in_group("attack") or a.get("damage")==null or contacts.has(a): return
    contacts[a]=true
    _on_hurt_box_hurt(int(a.damage),Vector2.ZERO,0,str(a.name))
    if a.has_method("enemy_hit"): a.enemy_hit(1)

func kill_by_facemelt(_drop):
    if index<0: _on_hurt_box_hurt(hp,Vector2.ZERO,0,"Facemelt")

func _apply_status_effect(effect,duration,params={}):
    if effect not in ["charm","freeze","slow","stun","burn","poison"]: return
    if index>=0 and effect not in ["burn","poison"]: return
    var interval=maxf(0.1,params.get("tick_interval",0.5))
    _status_effects[effect]={"left":duration,"period":interval,
        "next":_status_effects.get(effect,{}).get("next",interval),
        "damage":params.get("damage",enemy_damage)}
    if effect=="charm": _is_charmed=true

func tick_effects(dt,champion):
    for effect in _status_effects.keys():
        var state=_status_effects[effect]
        state.left-=dt
        state.next-=dt
        if state.next<=0:
            state.next+=state.period
            if effect in ["burn","poison"]:
                _on_hurt_box_hurt(state.damage,Vector2.ZERO,0,effect)
            elif effect=="charm" and champion and position.distance_to(champion.position)<62:
                champion._on_hurt_box_hurt(state.damage,Vector2.ZERO,0,"Rebellion")
        if state.left<=0: _status_effects.erase(effect)
    _is_charmed=_status_effects.has("charm")

func _on_hurt_box_hurt(n,angle,force,weapon="Record"):
    if hp<=0 or guard>0 or n<=0 or _is_charmed: return
    var floor_hp := (3-phase)*int(maximum/3.0) if phase>0 else 0
    var dealt := mini(hp-floor_hp,int(n))
    hp-=dealt
    flash=0.09
    if index<0: knockback=angle*minf(force,65)
    var pause = get_tree().get_first_node_in_group("pause_menu")
    if pause and pause.has_method("add_damage"): pause.add_damage(weapon,dealt)
    if hp<=0:
        remove_from_array.emit(self)
        fallen.emit(self)
        queue_free()
    elif hp==floor_hp:
        phase+=1
        guard=1.6
        movement.emit(phase)

func step(dt,target):
    age+=dt
    guard-=dt
    flash-=dt

    var heading=position.direction_to(target)
    if index==12:
        position=position.move_toward(Vector2(320+sin(age*0.86)*210,135+sin(age*1.8)*72),dt*110)
    elif not _status_effects.has("freeze") and not _status_effects.has("stun"):
        var speed=37+index*1.6 if index>=0 else 46.0
        if index>=0:
            heading=heading.rotated(sin(age*2)*0.72)
            if position.distance_to(target)<80: heading=heading.rotated(1.9)
        if _status_effects.has("slow"): speed*=0.5
        position+=(heading*speed+knockback)*dt
        knockback=knockback.move_toward(Vector2.ZERO,dt*150)
    if index>=0:
        sprite.position.y=sin(age*3)*3-12
        if index==12:
            sprite.rotation=0.045*sin(age*2)
            sprite.scale=Vector2.ONE*(162+phase*9+sin(age*4)*3)/MASK.get_width()
            tint=[Color.WHITE,Color("bb73ff"),Color("ff5491"),Color("ffb141")][phase]
        sprite.frame=int(age*8)%(sprite.hframes*sprite.vframes)
        if index<12: sprite.flip_h=heading.x<0
        sprite.modulate=Color(2.6,2.6,2.6) if flash>0 else Color.WHITE
    queue_redraw()

func _draw():
    if index<0:
        draw_colored_polygon(PackedVector2Array([Vector2(-10,-12),Vector2(0,-5),Vector2(10,-12),Vector2(7,4),Vector2(0,13),Vector2(-7,4)]),Color("20082e"))
        draw_arc(Vector2.ZERO,9,0,TAU,16,tint,1.5,true)
        draw_circle(Vector2.ZERO,6 if _is_charmed else 3,Color.AQUA if _is_charmed else (Color.WHITE if flash>0 else tint))
        return
    var r=radius+7+sin(age*4)*2
    draw_circle(Vector2.ZERO,r,Color("140820ba"))
    for j in 6:
        var a=age+j*TAU/6
        draw_arc(Vector2.ZERO,r,a,a+0.74,16,Color.WHITE if guard>0 else tint,2,true)
