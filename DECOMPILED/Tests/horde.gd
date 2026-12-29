extends "res://Tests/black_pit.gd"
class Contact extends Node:
    var damage=1
class Musician extends CharacterBody2D:
    var hp=100
    var cases
    var guitars
    var wins=0
    func _on_boss_defeated(): wins+=1
class Fight extends Node:
    var active=[]
    var spent=[]
    func flash(_i,_p,_r,_c,_d): pass
class Coin extends Area2D:
    var target=null
    var velocity=Vector2.ONE
    var max_fall_y=0.0
    var is_collected=false
    func _ready(): add_to_group("pickup")
    func set_initial_velocity(v): velocity=v
class Sp extends "res://Utility/enemy_spawner.gd":
    func _ready(): set_physics_process(false)
    func _should_trigger_special_event(_m:float) -> bool: return false
    func apply_enemy_scaling(_e:Node,_t:int) -> void: pass
    func _assign_movement_pattern(_e:Node,_t:int) -> void: pass
    func get_random_position(): return Vector2(294,234)
    func _attach_miniboss_widget(widget:Node,_mob:Node,_gate:int)->void: widget.free()
class Wave extends Resource:
    var enemy:PackedScene
    var time_start=9999
    var time_end=10000
    var enemy_num=0
    var enemy_spawn_delay=1.0
    var spawn_delay_counter=0
class Replica extends Node2D:
    signal remove_from_array(node)
    signal boss_defeated
    var hp=2
    var enemy_damage=1
    var movement_speed=20.0
    var experience=1
    var movement_pattern=0
    func _apply_miniboss_tint(): pass

func run():
    var w=root.get_node("Global")
    assert(load("res://Enemy/enemy.gd").can_instantiate())
    w.switch_profile("Sandbox")
    var stage=Node2D.new()
    stage.scene_file_path="res://World/level2.tscn"
    var h=Musician.new()
    h.name="Player"
    h.add_to_group("player")
    h.position=Vector2(423,319)
    stage.add_child(h)
    var combat=Fight.new()
    combat.name="Ascensions"
    h.add_child(combat)
    h.cases=load("res://Ascension/cases.gd").new()
    h.add_child(h.cases)
    h.cases.set_process(false)
    var sp=Sp.new()
    sp.name="EnemySpawner"
    stage.add_child(sp)
    var timer=Timer.new()
    timer.name="Timer"
    sp.add_child(timer)
    var loot=Node2D.new()
    loot.name="Loot"
    stage.add_child(loot)
    var src=Sprite2D.new()
    src.texture=ImageTexture.create_from_image(Image.create(1536,1024,false,Image.FORMAT_RGBA8))
    src.scale=Vector2.ONE*1.2
    stage.add_child(src)
    root.add_child(stage)
    var board=Floor.new()
    assert(board.prepare(src))
    stage.add_child(board)
    Pit.mount(stage,board)
    var pit=stage.get_node("BlackPit")
    assert(pit.solid and pit.normal.connected and pit.heavy.connected)
    await frames()
    var center=Vector2(294,234)
    var containers=StaticBody2D.new()
    containers.add_to_group("container")
    containers.position=center
    stage.add_child(containers)
    var gem=Area2D.new()
    gem.position=center
    loot.add_child(gem)
    var coin=Coin.new()
    coin.position=center-Vector2(0,64)
    coin.max_fall_y=center.y
    stage.add_child(coin)
    h.cases.drop(center)
    assert(not pit.normal.occupied(pit.normal.cell(h.cases.drops[0].global_position)))
    await frames()
    assert(not pit.blocked(gem.position) and not pit.blocked(containers.position))
    coin.position=center
    await physics_frame
    await physics_frame
    assert(not pit.blocked(coin.global_position) and coin.velocity==Vector2.ZERO)
    coin.target=h
    coin.position=center
    pit.sweep()
    assert(coin.position==center)
    pit.toggle()
    h.cases.drop(center)
    pit.toggle()
    assert(not pit.blocked(h.cases.drops[1].global_position))
    assert(pit.solid)
    for n in 192:
        var e=Node2D.new()
        if n%3==0: e.set_meta("case_gate",300)
        var at=sp._safe_spawn(e,center+Vector2.from_angle(n)*30)
        assert(not pit.blocked(at,42 if n%3==0 else 14))
        e.free()
    print("DROP_PASS XP, barrel, landing, magnet, chests and 192 spawn decisions")
    var crowd=[]
    var states=[]
    for i in 96:
        var body=actor(16)
        if i%8==0: body.set_meta("case_gate",300)
        stage.add_child(body)
        crowd.append(body)
        states.append({})
    for trial in [[Vector2(252,65),Vector2(252,327)],[Vector2(660,220),Vector2(660,420)],[Vector2(235,418),Vector2(235,305)],[Vector2(-86,192),Vector2(465,192)]]:
        h.position=trial[1]*1.2
        pit.update_pool(true)
        for i in 96:
            crowd[i].position=trial[0]*1.2+Vector2(i%16-8,i/16-3)*4
            states[i]={}
        await physics_frame
        await physics_frame
        var active=crowd.duplicate()
        var start=Time.get_ticks_usec()
        for tick in 330:
            pit.time+=0.05
            for i in 96:
                if active[i]==null: continue
                var e=crowd[i]
                var v=pit.steer(e,e.position.direction_to(h.position),states[i])
                e.move_and_collide(v*4.0)
                if e.position.distance_to(h.position)<13: active[i]=null
            if tick%20==0 and active.count(null)==96: break
        print("Reached ",active.count(null)," /96 ",trial," in ",(Time.get_ticks_usec()-start)/1000,"ms")
        for i in 96:
            if active[i]!=null:
                print("STRANDED ",i," ",crowd[i].position," aim ",states[i].aim)
                break
        assert(active.count(null)==96)
    assert(pit.routes>0 and pit.normal.builds<=4 and pit.heavy.builds<=4)
    for obj in crowd: obj.free()
    # Use the production enemy script and move_and_slide in addition to the batch probes.
    var mob=actor(16)
    mob.set_script(load("res://Enemy/enemy.gd"))
    var anim=AnimationPlayer.new()
    anim.name="AnimationPlayer"
    var lib=AnimationLibrary.new()
    lib.add_animation("walk",Animation.new())
    anim.add_animation_library("",lib)
    mob.add_child(anim)
    var sprite=Sprite2D.new()
    sprite.name="Sprite2D"
    mob.add_child(sprite)
    var audio=Node.new()
    audio.name="snd_hit"
    mob.add_child(audio)
    var box=Contact.new()
    box.name="HitBox"
    mob.add_child(box)
    mob.position=Vector2(294,85)
    h.position=Vector2(294,380)
    mob.movement_speed=240
    sp.add_child(mob)
    assert(mob.pit==pit)
    for tick in 280:
        await physics_frame
        if mob.position.distance_to(h.position)<15: break
    assert(mob.position.distance_to(h.position)<15)
    mob.set_physics_process(false)
    mob.position=Vector2(294,90)
    mob.pull_to(center,200)
    assert(mob.position.y<175 and not pit.blocked(mob.position))
    mob.knockback=Vector2.DOWN*1800
    mob._physics_process(1.0/60)
    assert(not pit.blocked(mob.position))
    mob.free()
    pit.detail=2
    pit.queue_redraw()
    await frames()
    print("MOTION_PASS production chase, pull, knockback")
    var model=Replica.new()
    for id in ["black15","black18"]:
        var wave=Wave.new()
        wave.enemy=PackedScene.new()
        assert(wave.enemy.pack(model)==OK)
        wave.enemy.take_over_path("res://Enemy/"+id+".tscn")
        sp.spawns.append(wave)
    model.free()
    sp._cache_enemy_scenes()
    for gate in [300,600,900,1080,1180]:
        sp.time=gate-1
        sp._on_timer_timeout()
        if gate<1180: assert(sp._miniboss_spawned.has(gate))
        for e in sp.enemy_array: assert(not pit.blocked(e.global_position))
    assert(sp.boss_spawned)
    sp.enemy_array[-1].boss_defeated.emit()
    assert(h.wins==1)
    await frames()
    stage.free()
    print("HORDE_PASS normal, heavy, 4 gates and final victory signal")
    quit()
