extends "res://Tests/horde.gd"
const Catalog=preload("res://World/venues.gd")
const ORDER=["world","level2","level3","level4","level5","level6","level7","level8","level9","level10","level11","level12"]
const PREFIX=["death","black","enemy","doom","power","glam","folk","prog","indus","nu","viking","punk"]
const ZOOM=[0.55,1.2,1.47,0.685,1.44,0.6,0.8,1.0,0.8,1.0,0.8,0.8]

func run():
    var w=root.get_node("Global")
    w.switch_profile("Sandbox")
    seed(8066)
    var paths={}
    if OS.has_environment("TOUR_IMAGES"):
        paths=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("TOUR_IMAGES")))
    var tested=0
    for idx in ORDER.size():
        var id=ORDER[idx]
        if OS.has_environment("VENUE") and id!=OS.get_environment("VENUE"): continue
        var size=Pit.SIZE if id=="level2" else Catalog.DATA[id][1]
        var stage=Node2D.new()
        stage.scene_file_path="res://World/"+id+".tscn"
        var h=Musician.new()
        h.name="Player"
        h.add_to_group("player")
        h.position=Vector2(323,182)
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
        var par=ParallaxBackground.new()
        par.name="ParallaxBackground"
        stage.add_child(par)
        var layer=ParallaxLayer.new()
        layer.name="ParallaxLayer"
        par.add_child(layer)
        var src=Sprite2D.new()
        src.name="Sprite2D"
        src.centered=false
        if not paths.is_empty():
            var im=Image.load_from_file(paths[id])
            assert(im and im.get_size()==Vector2i(size),id+" image size mismatch")
            src.texture=ImageTexture.create_from_image(im)
        else: src.texture=ImageTexture.create_from_image(Image.create(int(size.x),int(size.y),false,Image.FORMAT_RGBA8))
        src.scale=Vector2.ONE*ZOOM[idx]
        if id=="level3": src.position=Vector2(-458.00006,-653.99994)
        layer.add_child(src)
        sp.ready.connect(func(): Floor.pilot(stage))
        root.add_child(stage)
        var pit=stage.get_node("BlackPit")
        assert(pit.solid and pit.stage_key==id and pit.normal.connected and pit.heavy.connected)
        assert(not pit.blocked(h.position))
        var board=pit.ground
        assert(board.origin==src.position and board.period.is_equal_approx(size*src.scale))
        var area=0.0
        for poly in pit.outlines:
            for i in poly.size(): area+=poly[i-1].cross(poly[i])*0.5
        assert(absf(area)<size.x*size.y*0.1)
        var crowd=[]
        for i in 96:
            var body=actor(16)
            if i%8==0: body.set_meta("case_gate",300)
            stage.add_child(body)
            crowd.append(body)
        for poly in pit.outlines:
            var rect=Rect2(poly[0],Vector2.ZERO)
            for p in poly: rect=rect.expand(p)
            var at=board.origin+rect.get_center()*src.scale
            assert(pit.blocked(at))
            for offset in [Vector2.ZERO,Vector2(-2,3),Vector2(3,-2)]:
                var hit=at+board.period*offset
                assert(pit.blocked(hit))
                for j in 16:
                    var q=sp._safe_spawn(crowd[j],hit)
                    var pad=42 if j%8==0 else 14
                    assert(q.is_finite() and not pit.blocked(q,pad),"%s spawn blocked at %s from %s pad %d tile %s"%( [id,q,hit,pad,offset] ))
                    assert(q.distance_to(h.position)+0.1>=hit.distance_to(h.position))
                var gem=Area2D.new()
                gem.position=hit
                loot.add_child(gem)
                h.cases.drop(hit)
                await process_frame
                assert(not pit.blocked(gem.position,12) and not pit.blocked(h.cases.drops[-1].global_position,12))
            if id=="level6":
                # Simulate stale grid entries for both sizes under every Glam landmark.
                for j in [0,1]:
                    var field=pit.heavy if j==0 else pit.normal
                    var cell=field.cell(at)
                    var slot=posmod(cell.y,field.H)*field.W+posmod(cell.x,field.W)
                    var saved=field.blocked[slot]
                    field.blocked[slot]=0
                    var unsafe=at+board.period*Vector2(-2,3)
                    var valid=sp._safe_spawn(crowd[j],unsafe)
                    field.blocked[slot]=saved
                    assert(not pit.blocked(valid,42 if j==0 else 14))
                    assert(valid.distance_to(h.position)+0.1>=unsafe.distance_to(h.position))
            var dy=Vector2(0,rect.size.y*src.scale.y/2+94)
            h.position=pit.heavy.nearest(at+dy)
            pit.update_pool(true)
            var states=[]
            for i in 96:
                var pt=at-dy+Vector2(i%16-8,i/16-3)*4
                crowd[i].position=pit.heavy.nearest(pt) if pit.blocked(pt,14) else pt
                states.append({})
            await physics_frame
            await physics_frame
            var active=crowd.duplicate()
            for tick in 330:
                pit.time+=0.05
                for i in 96:
                    if active[i]==null: continue
                    var e=active[i]
                    var v=pit.steer(e,e.position.direction_to(h.position),states[i])
                    e.move_and_collide(v*4.0)
                    if e.position.distance_to(h.position)<13: active[i]=null
                if tick%20==0 and active.count(null)==96: break
            if active.count(null)!=96:
                for j in 96:
                    if active[j]!=null:
                        print("Stuck ",id," ",at," ",j," ",active[j].position," -> ",states[j].aim," goal ",h.position)
                        break
            assert(active.count(null)==96,id+" horde failed")
        assert(pit.routes>0)
        for body in crowd: body.free()
        var model=Replica.new()
        for suffix in ["15","18"]:
            var wave=Wave.new()
            wave.enemy=PackedScene.new()
            assert(wave.enemy.pack(model)==OK)
            wave.enemy.take_over_path("res://Enemy/"+PREFIX[idx]+suffix+".tscn")
            sp.spawns.append(wave)
        model.free()
        sp.legends=preload("res://Career/legends.gd").mount(sp,h,w.selected_character)
        assert(sp.legends and sp.legends.venue==preload("res://Career/progression.gd").stops().find(id))
        sp._cache_enemy_scenes()
        for gate in [300,600,900,1080,1180]:
            sp.time=gate-1
            sp._on_timer_timeout()
            assert(sp.legends.active[0]==-2)
            var lines=preload("res://Career/legend_lines.gd")
            var slot=[300,600,900,1080,1180].find(gate)
            var region=sp.legends.venue
            var title=lines.CITIES[region][0] if slot==4 else lines.MINIS[region][slot]
            assert(sp.legends.active[1].begins_with(title.to_upper()))
            if gate<1180: assert(sp._miniboss_spawned.has(gate))
            for e in sp.enemy_array: assert(not pit.blocked(e.global_position))
        assert(sp.boss_spawned and pit.large_actor(sp.enemy_array[-1]))
        sp.enemy_array[-1].boss_defeated.emit()
        assert(h.wins==1)
        pit.toggle()
        assert(Pit.bypass.has(id))
        pit.toggle()
        assert(pit.solid and Pit.bypass.is_empty())
        pit.detail=2
        pit.queue_redraw()
        await frames()
        pit.open_map()
        await frames()
        pit.close_map(false)
        print("VENUE ",id," ",pit.venue," solids ",pit.outlines.size()," open % ",snappedf(100-absf(area)*100/(size.x*size.y),0.01)," rescues ",pit.saved_loot," fallback ",pit.fallback_count)
        assert(pit.fallback_count==0)
        # The sandbox switch must never disable the same stage in career.
        pit.toggle()
        assert(Pit.bypass.has(id))
        pit.free()
        h.remove_meta("pit")
        w.switch_profile("Fresh")
        Pit.mount(stage,board)
        var live=stage.get_node("BlackPit")
        assert(live.solid and not live.sandbox and live.hud==null)
        key(KEY_K)
        key(KEY_L)
        await physics_frame
        assert(live.solid and not live.editing and not paused)
        Pit.bypass.erase(id)
        stage.free()
        w.switch_profile("Sandbox")
        tested+=1
    assert(tested==(1 if OS.has_environment("VENUE") else 12))
    print("VENUES_PASS ",tested)
    quit()
