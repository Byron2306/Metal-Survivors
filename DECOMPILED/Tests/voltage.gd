extends "res://Tests/instruments.gd"
const V=preload("res://Utility/voltage.gd")
const FX=preload("res://Utility/base_fx.gd")

func run():
    var p=Vector2(117,180)
    for dir in [Vector2.RIGHT,Vector2.DOWN,Vector2(-0.6,0.8)]:
        var dest=p+dir*50
        var trace=V.path(p,dest,1,true)
        assert(trace[0]==p and trace[-1]==dest and trace!=V.path(p,dest,2,true))
        assert(absf((trace[3]-p).dot(dir.orthogonal()))>0.01)
    var shot=load("res://Player/Attack/ice_spear.tscn").instantiate()
    shot.get_node("snd_play").autoplay=false
    root.add_child(shot)
    var visual
    for child in shot.get_children():
        if child.get_script()==FX: visual=child
    assert(visual!=null and visual.key=="ice_spear" and shot.sprite.self_modulate.a==0)
    assert(shot.damage==2 and shot.speed==100 and not shot.collision_shape.disabled)
    var forward=Vector2.from_angle(shot.rotation-3*PI/4)
    assert(forward.dot(shot.move_direction)>0.999)
    var h=musician()
    var r=h.guitars
    for i in 28:
        r.burst(i,p,70)
        r.burst(i,p,0,p+Vector2.DOWN*100)
    assert(r.sparks.size()==32)
    await frames()
    assert(visual.clock>0)
    r._physics_process(0.41)
    assert(r.sparks.size()==32)
    r._physics_process(0.06)
    assert(r.sparks.is_empty())
    for id in [5,8,13,14,18,22,26,27]:
        r.burst(id,p,0,p+Vector2.RIGHT*160)
    for id in [3,9,20,23]: r.burst(id,p,110)
    await frames()
    shot.queue_free()
    h.queue_free()
    await frames()
    print("VOLTAGE_PASS animated axes, shot stats, all 28 palettes, burst cap and expiry")
    quit()
