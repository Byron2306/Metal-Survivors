extends "res://Tests/garage.gd"
const Arena=preload("res://Finale/finale.tscn")
class Hero extends Node2D:
    var hp:=500
    var cases=self
    var guitars=self
    var boxes:=0
    var levels:=0
    var muted:=0.0
    func drop(_at): boxes+=1
    func heal(n): hp+=n
    func slain(): pass
    func change_time(_t): pass
    func _on_hurt_box_hurt(n,_a,_b): hp-=n
    func calculate_experiencecap(): return 8
    func calculate_experience(_xp): levels+=1
    func disable_random_weapon(n): muted=n
class Pick extends Area2D:
    var damage:=9
    var hits:=0
    func enemy_hit(n): hits+=n

func run():
    var w=root.get_node("Global")
    var c=w.career
    var who="axel_sprite.png"
    assert(not c.finale_open() and not c.begin("finale",who))
    for stage in P.stops():
        assert(not c.finale_open())
        assert(c.begin(stage,who))
        c.tick(1160)
        for gate in [300,600,900,1080]: c.miniboss(gate)
        for i in 2000: c.slain()
        assert(c.finish("win"))
    assert(c.finale_open() and not c.finale_open(true))
    assert(c.begin("finale",who) and not c.finish("win","secret"))
    assert(c.load_slot(c.slot,w.META_UPGRADES,c.root))
    assert(c.data.last.outcome=="interrupted" and not c.data.has("endings"))
    for result in ["quit","loss"]:
        assert(c.begin("finale",who) and c.finish(result))
        assert(not c.data.has("endings"))
    change_scene_to_file(w.GARAGE)
    await frames()
    current_scene.go_goal()
    assert(current_scene.page=="finale")
    check_layout(current_scene)
    await pad("ui_cancel")
    assert(current_scene.page=="")
    var buses=AudioServer.bus_count
    for secret in [false,true]:
        if secret: c.data.fragments=P.stops()
        w.lost_mix=secret
        assert(c.begin("finale",who))
        current_scene.queue_free()
        await frames()
        var a=Arena.instantiate()
        var h=Hero.new()
        h.name="Player"
        h.position=Vector2(320,225)
        a.add_child(h)
        root.add_child(a)
        current_scene=a
        await frames()
        assert(AudioServer.bus_count==buses+1)
        paused=true
        var before=a.elapsed
        await frames()
        assert(a.elapsed==before)
        paused=false
        a.wait=0
        await physics_frame
        await physics_frame
        var pick=Pick.new()
        pick.collision_layer=4
        pick.add_to_group("attack")
        var shape=CollisionShape2D.new()
        shape.shape=CircleShape2D.new()
        pick.add_child(shape)
        pick.position=a.lead.position
        a.add_child(pick)
        for i in 5: await physics_frame
        assert(pick.hits==1 and a.lead.hp<a.lead.maximum)
        pick.queue_free()
        a.summon(-1)
        var add=a.enemies[-1]
        add.position=a.lead.position
        var old_hp=a.lead.hp
        add._apply_status_effect("charm",1,{"damage":add.enemy_damage})
        add.tick_effects(0.51,a.lead)
        assert(add._is_charmed and a.lead.hp==old_hp-add.enemy_damage)
        add.tick_effects(0.51,a.lead)
        assert(not add._is_charmed)
        old_hp=add.hp
        for kind in ["burn","poison"]: add._apply_status_effect(kind,2,{"damage":3})
        add.tick_effects(0.51,a.lead)
        assert(add.hp==old_hp-6)
        add.kill_by_facemelt(false)
        for i in 12:
            assert(a.lead.index==i)
            var volume=a.sound.volume_db
            a.lead.kill_by_facemelt(true)
            a.lead._on_hurt_box_hurt(50000,Vector2.ZERO,0)
            await frames()
            assert(a.restored==i+1 and a.sound.volume_db>volume)
            a.wait=0
            await physics_frame
            await physics_frame
        assert(h.levels==12 and h.boxes==4)
        for phase in [1,2,3]:
            assert(a.move==phase)
            var life=a.lead.hp
            a.lead._on_hurt_box_hurt(50000,Vector2.ZERO,0)
            assert(a.lead.hp==life)
            a.lead.guard=0
            a.telegraph()
            assert(a.dangerous(h.position))
            a.resolve()
            if phase>=2: assert(h.muted==2.5)
            a.echo=0
            a._physics_process(0.02)
            assert(a.lead.hp<life)
            a.lead._on_hurt_box_hurt(50000,Vector2.ZERO,0)
        await frames(6)
        assert(c.data.last.ending==("secret" if secret else "standard"))
        assert(current_scene.secret==secret and AudioServer.bus_count==buses)
        current_scene.clock=22
        assert(current_scene.pages.size()==7)
        await pad("ui_accept")
        assert(current_scene.clock>=24 and current_scene.pages[-1][0]=="THANK YOU FOR PLAYING")
        await pad("ui_accept")
        assert(current_scene.page=="")
        current_scene.show_page("finale")
        check_layout(current_scene)
    assert(c.load_slot(c.slot,w.META_UPGRADES,c.root))
    assert(c.data.endings.standard==1 and c.data.endings.secret==1 and c.data.tour.size()==12)
    current_scene.replay("standard")
    await frames()
    current_scene.clock=1
    await pad("ui_cancel")
    assert(current_scene.page=="" and c.data.endings.standard==1)
    # Let the audio thread release the last credits playback before shutting down.
    await create_timer(0.45).timeout
    print("PASS R7 Tour, interrupted save, arena, attack, phases, mix, endings and replay")
    quit()
