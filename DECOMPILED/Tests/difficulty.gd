extends "res://Tests/tour.gd"
const D = preload("res://Career/difficulty.gd")
const Hazards = preload("res://Career/hazards.gd")
class Target extends Hero:
    var hp := 9999
    var damage := 0
    func _on_hurt_box_hurt(n,_a,_k): damage += n
class Monster extends Node2D:
    signal boss_defeated
    @export var hp := 500
    var experience := 5
    var movement_speed := 40.0
    var enemy_damage := 10
    var _drop_xp_chance := 1.0

func simulate(w):
    w.switch_profile("Sandbox")
    var hero := Target.new()
    root.add_child(hero)
    hero.add_to_group("player")
    var horde := Node.new()
    root.add_child(horde)
    for j in 96:
        var e := Node2D.new()
        horde.add_child(e)
        e.add_to_group("enemy")
    for mode in [1,2]:
        for i in 12:
            assert(w.career.begin(P.stops()[i],"axel_sprite.png",false,mode))
            var sp := Stage.new()
            var t := Timer.new()
            t.name="Timer"
            sp.add_child(t)
            root.add_child(sp)
            sp.bind_difficulty()
            var a = sp.arena
            assert(a.mode==mode and a.genre==i and a.get_child_count()==0)
            a.set_physics_process(false)
            var wave := Wave.new()
            wave.enemy=PackedScene.new()
            var model := Monster.new()
            if i==0: model.hp=10
            assert(wave.enemy.pack(model)==OK)
            model.free()
            wave.enemy.take_over_path("res://Enemy/"+P.BOSSES[i]+".tscn")
            sp.spawns.append(wave)
            sp.time=1179
            sp._on_timer_timeout()
            sp._on_timer_timeout()
            assert(sp.boss_spawned and sp.enemy_array.size()==1 and a.final and a.boss_hp==500)
            assert(a.phase==1 and a.clock==1180)
            for pct in [0.8,0.7,0.5,0.36,0.23]:
                a.boss.hp=int(pct*500)
                a._physics_process(0.001)
                assert(a.phase==(1+int(pct<=0.72)+int(pct<=0.38) if mode==1 else 1+int(pct<=0.82)+int(pct<=0.55)+int(pct<=0.25)))
            for heavy in [false,true]:
                a.pattern(Vector2.ZERO,0.4,heavy)
                assert(a.contains_point(Vector2.ZERO) and a.marks.size()<=5)
                var safe := false
                for k in 32:
                    if not a.contains_point(Vector2.from_angle(k*TAU/32.0)*36):
                        safe = true
                assert(safe)
            a.prepare()
            var before = hero.damage
            a._physics_process(a.warning-0.05)
            assert(hero.damage==before)
            a._physics_process(0.06)
            a._physics_process(0.07)
            assert(a.hits==1 and hero.damage>before)
            hero.position=Vector2(1000,1000)
            a._physics_process(0.25)
            if mode==2:
                assert(not a.marks.is_empty() and a.anchor==Vector2.ZERO)
                a._physics_process(a.warning+0.3)
            assert(a.hits==1 and a.marks.is_empty())
            hero.position=Vector2.ZERO
            a.prepare()
            if i==0:
                a.set_physics_process(true)
                paused=true
                var age = a.age
                await frames(4)
                assert(a.age==age)
                paused=false
            a.boss.boss_defeated.emit()
            a.boss.hp=0
            a._physics_process(0.1)
            assert(a.marks.is_empty() and not a.visible)
            sp.free()
            assert(w.career.finish("win"))
    assert(hero.wins==24 and get_node_count_in_group("enemy")==96)
    hero.free()
    horde.free()
    w.switch_profile("Fresh")
    assert(w.career.data.fame==0 and w.career.data.tour.is_empty())

func run():
    var w = root.get_node("Global")
    var c = w.career
    assert(w.gig("level3",false,1)==ERR_UNAUTHORIZED and w.gig("level3",true,2)==ERR_UNAUTHORIZED)
    assert(not c.begin("level3","axel",false,1) and not c.begin("level3","axel",true,2))
    var real = load("res://Utility/enemy_spawner.gd").new()
    for tier in 3:
        var enemy := Monster.new()
        enemy.enemy_damage = 500
        real.tier = tier
        real.apply_enemy_scaling(enemy,0)
        assert(enemy.hp==[500,590,690][tier] and enemy.enemy_damage==[500,540,580][tier])
        assert(is_equal_approx(enemy.movement_speed,[44.0,45.76,47.52][tier]))
        enemy.free()
    real.free()
    await simulate(w)
    c=w.career
    change_scene_to_file(w.GARAGE)
    await frames()
    current_scene.station(0)
    await click(current_scene.chart.tabs[1])
    assert(current_scene.chart.mode==1 and current_scene.chart.start.disabled)
    var pad_event=InputEventJoypadButton.new()
    pad_event.button_index=JOY_BUTTON_RIGHT_SHOULDER
    pad_event.pressed=true
    root.push_input(pad_event)
    await frames()
    assert(current_scene.chart.mode==2 and current_scene.chart.start.disabled)
    current_scene.back()
    for route in P.ROUTES:
        for id in route:
            assert(not D.won(c.data,id,0) and not D.allowed(c.data,id,1,true))
            c.data.fame=maxi(c.data.fame,12000)
            for k in 3:
                if k==1: assert(not c.begin(id,"axel",false,2))
                var old=c.data.fame
                assert(c.begin(id,"axel_sprite.png",false,k))
                c.tick(1180)
                for gate in [300,600,900,1080]: c.miniboss(gate)
                for n in 1000: c.slain()
                c.ascended(3)
                c.ascended(4)
                assert(c.finish("win") and not c.finish("win"))
                assert(c.data.last.earned==[1500,1250,1500][k])
                assert(c.data.fame==old+c.data.last.earned)
                assert(c.data.last.certificate==D.MEDALS[k] and D.medal(c.data,id)==k)
                assert(c.load_slot("Fresh",w.META_UPGRADES))
                assert(D.won(c.data,id,k) and c.data.charts[D.key(id,k)].kills==1000)
                assert(c.begin(id,"axel_sprite.png",false,k))
                assert(c.finish("win") and not c.data.last.has("certificate"))
                assert(c.data.last.earned==[500,625,750][k])
            for artist in P.BAND.slice(1):
                c.begin(id,artist+"_sprite.png")
                c.finish("win")
            assert(D.medal(c.data,id)==3 and c.data.last.platinum and c.data.unlocks.count("platinum."+id)==1)
    assert(P.complete(c.data) and c.data.charts.size()==36)
    assert(c.accept_contract())
    c.begin("level3","axel_sprite.png",false,2)
    c.miniboss(300)
    c.tick(60)
    c.finish("loss")
    assert(c.data.last.earned==277 and c.data.last.contract_bonus==150)
    c.begin("level3","axel_sprite.png",false,1)
    c.tick(120)
    assert(c.load_slot("Fresh",w.META_UPGRADES) and c.data.last.earned==25 and c.data.last.outcome=="interrupted")
    var cash=c.data.fame
    for j in 2: assert(c.load_slot("Fresh",w.META_UPGRADES) and cash==c.data.fame)
    w.return_home(true)
    await frames()
    check_layout(current_scene)
    current_scene.station(0)
    for k in 3:
        current_scene.chart.switch_tier(k)
        for i in 12:
            current_scene.chart.tiles[i].grab_focus()
            assert(not current_scene.chart.start.disabled)
            check_layout(current_scene)
    var p=Profile.new()
    assert(p.load_slot("Fresh",w.META_UPGRADES,"user://old"))
    p.begin("level3","axel_sprite.png")
    p.finish("win")
    for j in 2:
        p.data.erase("charts")
        p.data.revision+=1
        var body=JSON.stringify(p.data)
        assert(p.write_text(p.path(j),JSON.stringify({"version":1,"body":body,"checksum":body.sha256_text()})))
    assert(p.load_slot("Fresh",w.META_UPGRADES,"user://old"))
    assert(p.data.charts.size()==1 and p.data.charts["0/level3"].wins==1)
    assert(D.allowed(p.data,"level3",1,true) and not D.allowed(p.data,"world",1,true))
    assert(not D.allowed(p.data,"level3",2,true))
    print("DIFFICULTY_PASS 36 clears + replays, 144 pairs, 12 Platinum, 24 boss paths, hazards, pause, bonus, migration, input")
    quit()
