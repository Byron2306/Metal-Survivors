extends "res://Enemy/enemy.gd"
const Art=preload("res://Symphony/art.gd")
var kind=0
var solo=false
var clock=0.0
var cooldown=0.0
var base_size=1.0
var top_hp=0
var phase=1
var hall
var stroke=0
func _ready()->void:
    kind=int(scene_file_path.get_file().get_basename().trim_prefix("cast"))
    hall=get_parent().get_parent()
    solo=has_meta("case_gate")
    if kind==18:
        boss_resource_paths.append(scene_file_path)
        add_to_group("boss")
    super._ready()
    Global.career.encounter(self)
    anim.stop()
    sprite.hframes=1
    sprite.vframes=1
    sprite.frame=0
    sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    sprite.texture=Art.frame("lead",6) if kind==18 else Art.frame("cast",kind-2 if kind>13 else (kind-1)%12)
    var height=151.0 if kind==18 else (106.0 if solo else [67,81,65,72,76,85,68,59,74,67,63,59,74][(kind-1)%13])
    base_size=float(height)/float(sprite.texture.get_height())
    sprite.offset=Vector2(0,-sprite.texture.get_height()*0.5)
    sprite.position=Vector2(0,16)
    sprite.scale=Vector2.ONE*base_size
    default_facing_right=kind in [1,5,6,9,10,14]
    top_hp=hp
    clock=fmod(float(get_instance_id()),11.0)
    cooldown=1.55 if kind==18 or solo else randf_range(2.0,6.0)
    if kind==18: call_deferred("label_boss")
func label_boss():
    for w in get_parent().get_children():
        if w.get("boss")==self and w.has_node("Name"): w.get_node("Name").text="The Conductor of the Damned"

func _physics_process(dt:float)->void:
    super._physics_process(dt)
    if not is_instance_valid(player) or hp<=0 or _status_effects.has("freeze"):return
    clock+=dt
    cooldown-=dt
    var motion=sin(clock*8.0)
    sprite.position.y=15+motion*1.8
    sprite.rotation=motion*0.045
    sprite.scale.y=base_size*(1.0+0.025*motion)
    if kind==18:
        var next=3 if hp<top_hp*0.33 else (2 if hp<top_hp*0.66 else 1)
        if next>phase:
            phase=next
            cooldown=0.6
            if phase<=hall.playlist.size(): hall.change_track(phase-1)
            hall.say("THE CONDUCTOR","Crescendo. Bring down the house!" if phase==2 else "Sing until there is nothing left of you.",2.8)
        var pose=6 if cooldown>0.65 else (7 if cooldown>0.24 else 8)
        sprite.texture=Art.frame("lead",pose)
        base_size=151.0/sprite.texture.get_height()
        sprite.scale=Vector2.ONE*base_size
        sprite.offset=Vector2(0,-sprite.texture.get_height()*0.5)
    if cooldown>0 or _is_charmed or not is_instance_valid(hall):return
    if not hall.has_method("attack_cast"):return
    if kind==18 or solo:
        hall.attack_cast(self,kind,phase,stroke)
        stroke+=1
        cooldown=3.6-phase*0.55 if kind==18 else 3.4
    elif kind in [1,4,7,10] and global_position.distance_to(player.global_position)<235:
        hall.attack_cast(self,kind,1,0)
        cooldown=7.8
    else:
        cooldown=1.6
