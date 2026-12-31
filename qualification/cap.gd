extends SceneTree
func _initialize():call_deferred("run")
func run():
    seed(1416)
    var w=root.get_node("Global")
    w.switch_profile("Sandbox")
    w.free_play=true
    w.selected_level="res://Symphony/hall.tscn"
    w.selected_character="res://Symphony/seraphina_sprite.png"
    var stage=load(w.selected_level).instantiate()
    root.add_child(stage)
    current_scene=stage
    for i in 4:await process_frame
    var h=stage.get_node("Player")
    h.debug_god_mode=true
    var s=get_first_node_in_group("enemy_spawner")
    s.timer.stop()
    s.time=1160
    var b=load("res://Utility/crowd_limit.gd")
    var meter=b.ledger(s)
    paused=false
    for n in 90:s._spawn_from_dynamic_pool()
    assert(s.crowd_cap==48 and get_node_count_in_group("enemy")==40)
    for n in 16:s._spawn_special_event()
    assert(get_node_count_in_group("enemy")==43)
    for e in get_nodes_in_group("enemy"):
        e.set_physics_process(false)
        e._fire_flanker_volley()
    assert(meter.live>=11 and meter.live<=12)
    var regular=meter.live
    var actor=get_first_node_in_group("enemy")
    for i in 4:stage.attack_cast(actor,18,3,1)
    assert(meter.live==24 and stage.shots.size()==24-regular)
    var packed=load("res://Enemy/flanker_projectile.tscn")
    assert(b.launch(actor,packed)==null)
    await process_frame
    assert(get_node_count_in_group("enemy_projectile")==regular)
    for e in get_nodes_in_group("enemy_projectile"):e.free()
    for a in stage.shots:a[2]=0
    stage._physics_process(0.016)
    assert(meter.live==0 and meter.regular==0)
    for i in 24:
        var shot=b.launch(s,packed)
        assert(shot!=null)
        s.add_child(shot)
    assert(b.launch(s,packed)==null)
    for e in get_nodes_in_group("enemy_projectile"):e.free()
    assert(meter.live==0)
    print("FIRE_PASS simultaneous regular=",regular," combined=",meter.peak," cleared=",meter.live)
    for gate in [300,600,900,1080,1180]:
        s.time=gate-1
        s._on_timer_timeout()
        assert(get_node_count_in_group("enemy")<=48)
        if gate<1180:
            assert(s._miniboss_spawned.has(gate))
            assert(get_nodes_in_group("enemy").any(func(e):return e.get_meta("case_gate",-1)==gate))
    assert(s.boss_spawned and get_node_count_in_group("enemy")==48)
    print("CAP_PASS normal=40 special=43 gates=4 final=48")
    for k in 6:await process_frame
    stage.free()
    for k in 32:
        await process_frame
        OS.delay_msec(12)
    assert(get_node_count_in_group("enemy")==0)
    quit()
