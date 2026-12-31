extends SceneTree
func _initialize():call_deferred("run")
func run():
    var w=root.get_node("Global")
    w.switch_profile("Sandbox")
    w.free_play=true
    w.selected_level="res://Symphony/hall.tscn"
    w.selected_character="res://Symphony/seraphina_sprite.png"
    var stage=load(w.selected_level).instantiate()
    root.add_child(stage)
    current_scene=stage
    for i in 5:await process_frame
    var hero=stage.get_node("Player")
    var sp=get_first_node_in_group("enemy_spawner")
    sp.timer.stop()
    paused=false
    hero.debug_god_mode=true
    var loot=get_first_node_in_group("loot")
    var drops=load("res://Objects/experience_gem.gd")
    var scene=load("res://Objects/experience_gem.tscn")
    sp.time=1160
    sp._spawn_from_dynamic_pool()
    var foe=get_first_node_in_group("enemy")
    foe._facemelt_drop=1
    foe.experience=27
    foe.global_position=hero.global_position+Vector2(350,50)
    foe.death()
    await process_frame
    assert(get_node_count_in_group("xp_gems")==1)
    var actual=get_first_node_in_group("xp_gems")
    assert(actual.tier==2 and actual.collect()==27)
    var total=0
    var boosted=0
    hero.xp_multiplier=1.25
    var pos=hero.global_position+Vector2(450,20)
    for i in 10000:
        var value=[1,5,25,4,24,6,3][i%7]
        total+=value
        boosted+=ceili(value*1.25)
        drops.call_deferred("deposit",loot,scene,pos,value)
    await process_frame
    var gems=get_nodes_in_group("xp_gems")
    assert(gems.size()==80)
    assert(gems[0].tier==0 and gems[1].tier==1 and gems[2].tier==2)
    var sum=0
    var awards=0
    var gold=0
    for g in gems:
        sum+=g.experience
        awards+=g.boosted_souls(1.25)
        if g.tier==3:gold+=1
        assert(not g.is_physics_processing() and g.sprite.texture and g.sprite.modulate==Color.WHITE)
    assert(gold==1 and total==sum and awards==boosted)
    var bank=loot.get_meta("soul_bank")
    var reported=bank.boosted_souls(1.25)
    var before=hero.experience+hero.collected_experience
    var limit=hero.calculate_experiencecap()
    hero._on_collect_area_area_entered(bank)
    assert(hero.experience+hero.collected_experience+limit==reported+before)
    assert(bank.collect()==0)
    paused=false
    drops.deposit(loot,scene,pos,9)
    drops.deposit(loot,scene,pos,13)
    var next=loot.get_meta("soul_bank")
    assert(next!=bank and next.experience==22 and next.tier==3)
    var magnet=load("res://Objects/special_pickup.tscn").instantiate()
    magnet.pickup_kind=3
    stage.add_child(magnet)
    magnet.collect()
    for g in get_nodes_in_group("xp_gems"):
        assert(g.target==hero and g.is_physics_processing())
        g.collect()
    assert(get_node_count_in_group("xp_gems")==0)
    var shot=load("res://Enemy/flanker_projectile.tscn").instantiate()
    shot.setup(Vector2.UP,180.0,7)
    stage.add_child(shot)
    assert(shot.sprite.texture.get_width()==256 and shot.damage==7 and shot.velocity==Vector2.UP*180 and shot.get_node("CollisionShape2D").shape.radius==8)
    hero.javelin_level=4
    hero.tornado_level=4
    var horn=load("res://Player/Attack/javelin.tscn").instantiate()
    stage.add_child(horn)
    horn.global_position=hero.global_position
    var skull=load("res://Player/Attack/tornado.tscn").instantiate()
    skull.last_movement=Vector2.RIGHT
    stage.add_child(skull)
    skull.global_position=hero.global_position
    var hf=horn.get_child(-1)
    var sf=skull.get_child(-1)
    assert(hf.key=="javelin" and sf.key=="tornado")
    var phases={}
    for i in 30:
        sf._process(0.033)
        phases[sf.phase]=true
    assert(phases.size()==4 and sf.icon.get_width()==224)
    horn.attack_timer.start(0.2)
    hf._process(0.05)
    assert(hf.phase==1)
    horn.fired=true
    hf._process(0.05)
    assert(hf.phase==2 and hf.icon.get_width()==224)
    var fake=Node2D.new()
    stage.add_child(fake)
    fake.add_to_group("enemy")
    hf.struck(fake)
    sf.struck(fake)
    fake.free()
    hf._process(0.03)
    sf._process(0.03)
    assert(hf.phase==3 and sf.phase==2)
    horn.fired=false
    horn.attack_timer.stop()
    hf._process(0.2)
    assert(hf.phase==0)
    print("RIFF_PASS charge flight impact recovery and skull cycle")
    print("SOUL_PASS 10000 drops 80 visible 1 overflow raw=",sum," boosted=",awards," vacuum, reclaim, bolt")
    stage.free()
    for i in 30:
        await process_frame
        OS.delay_msec(12)
    quit()
