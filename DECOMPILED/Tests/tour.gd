extends "res://Tests/garage.gd"
class FakeBoss extends Node2D:
    signal boss_defeated
class Wave extends Resource:
    var enemy:PackedScene
class Hero extends Node2D:
    var wins := 0
    func _on_boss_defeated():
        wins += 1
class Stage extends "res://Utility/enemy_spawner.gd":
    func _ready(): set_physics_process(false)
    func apply_enemy_scaling(_e:Node,_t:int) -> void: pass
    func get_random_position(): return Vector2.ZERO

func saturated():
    var stage := Node2D.new()
    root.add_child(stage)
    var hero := Hero.new()
    stage.add_child(hero)
    hero.add_to_group("player")
    for i in 96:
        var enemy := Node2D.new()
        stage.add_child(enemy)
        enemy.add_to_group("enemy")
    for name in P.BOSSES:
        var sp := Stage.new()
        var timer := Timer.new()
        timer.name="Timer"
        sp.add_child(timer)
        stage.add_child(sp)
        var wave := Wave.new()
        wave.enemy = PackedScene.new()
        var model := FakeBoss.new()
        assert(wave.enemy.pack(model)==OK)
        model.free()
        wave.enemy.take_over_path("res://Enemy/"+name+".tscn")
        sp.spawns.append(wave)
        sp._cache_enemy_scenes()
        assert(sp._all_enemy_scenes.is_empty())
        sp.time=1179
        sp._on_timer_timeout()
        sp._on_timer_timeout()
        assert(sp.boss_spawned and sp.enemy_array.size()==1)
        sp.enemy_array[0].boss_defeated.emit()
        sp.free()
    assert(hero.wins==12)
    stage.free()

func run():
    var w = root.get_node("Global")
    var c = w.career
    var stops := P.stops()
    assert(stops.size()==12)
    saturated()
    for i in 12:
        var id = stops[i]
        assert(c.STAGES[id]==P.GENRES[i])
        var path:String = "res://World/"+id+".tscn"
        var source = FileAccess.get_file_as_string(path)
        assert(source.contains("res://Enemy/"+P.BOSSES[i]+".tscn") and source.contains("time_start = 1180"),path)
        if i%4:
            var test = c.blank()
            test.fame = 40000
            assert(not P.venues(test)[id].ready)
            test.tour = [stops[i-1]]
            test.fame = P.ACTS[i%4]-1
            assert(not P.venues(test)[id].ready)
            test.fame += 1
            assert(P.venues(test)[id].ready)
    assert(not P.complete(c.data))
    change_scene_to_file(w.GARAGE)
    await frames()
    var room = current_scene
    await click(room.buttons[0])
    var map = room.chart
    for i in 12:
        var pos = map.get_global_transform_with_canvas()*map.point(i)
        for down in [true,false]:
            var event := InputEventMouseButton.new()
            event.button_index=MOUSE_BUTTON_LEFT
            event.position=pos
            event.pressed=down
            root.push_input(event,true)
            await process_frame
        assert(map.picked==i and map.start.disabled==(i%4!=0))
        check_layout(room)
    map.tiles[0].grab_focus()
    for line in 3:
        for act in 4:
            assert(map.picked==line*4+act)
            await pad("ui_right")
        if line<2:
            await pad("ui_down")
    await click(room.buttons[12])
    assert(room.page=="albums")
    await pad("ui_cancel")
    assert(room.buttons[0].has_focus())
    for act in 4:
        for route in P.ROUTES:
            var id = route[act]
            assert(P.venues(c.data)[id].ready)
            c.begin(id,"axel_sprite.png")
            for i in 3000:
                c.slain()
            for gate in [300,600,900,1080]:
                c.miniboss(gate)
            c.ascended(0)
            c.ascended(1)
            assert(c.finish("win") and not c.finish("win"))
            assert(c.data.last.first_bonus==500 and c.data.last.bronze)
            for kind in ["album.","bronze.","trophy."]:
                assert(c.data.unlocks.count(kind+id)==1)
            assert(c.load_slot(c.slot,w.META_UPGRADES))
            c.begin(id,"stryker_sprite.png")
            assert(c.finish("win") and c.data.last.first_bonus==0 and not c.data.last.has("bronze"))
            assert(c.data.records[id].wins==2 and c.data.records[id].artists.size()==2 and c.data.records[id].kills==3000)
    assert(P.complete(c.data) and c.data.unlocks.count("tour.complete")==1)
    w.return_home(true)
    await frames()
    assert(current_scene.page=="report")
    check_layout(current_scene)
    await click(current_scene.buttons[1])
    assert(current_scene.page=="albums")
    check_layout(current_scene)
    for i in 12:
        current_scene.chart.tiles[i].grab_focus()
        assert(not current_scene.chart.start.disabled)
        check_layout(current_scene)
    var p=Profile.new()
    assert(p.load_slot("Fresh",w.META_UPGRADES,"user://non-tour"))
    p.begin("level3","axel_sprite.png",true)
    assert(p.finish("win") and p.data.tour.is_empty() and p.data.records.is_empty())
    p.begin("level3","axel_sprite.png")
    assert(p.finish("win") and p.data.last.bronze and p.data.last.first_bonus==0)
    p.begin("level3","axel_sprite.png")
    p.tick(120)
    p.finish("quit")
    assert(p.data.records.level3.minutes==20 and p.data.records.level3.wins==1)
    var earned = p.data.fame
    for i in 2:
        p.data.erase("records")
        p.data.unlocks=[]
        p.data.revision+=1
        var body=JSON.stringify(p.data)
        assert(p.write_text(p.path(i),JSON.stringify({"version":1,"body":body,"checksum":body.sha256_text()})))
    assert(p.load_slot("Fresh",w.META_UPGRADES,"user://non-tour"))
    assert("album.level3" in p.data.unlocks and p.data.fame==earned and p.data.records.level3.minutes==2)
    print("TOUR_PASS 12 pins / 12 controller stops / 12 full-cap boss signals / album migration / 24 wins / sealed finale")
    quit()
