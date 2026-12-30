extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var poster=load("res://Symphony/poster.gd").new()
    root.add_child(poster)
    poster.toggle()
    assert(poster.card.visible)
    poster.toggle()
    poster.free()
    assert(load("res://World/menu.gd").can_instantiate())
    var wallet=root.get_node("Global")
    var host=wallet.career
    var initial=JSON.stringify(host.data)
    var old_stage=wallet.selected_level
    var old_key=wallet.selected_character
    var screen=load("res://World/loading_screen.tscn")
    var seen={}
    var opener_id=0
    var art_keys=load("res://Symphony/portraits.gd").ACTS
    for artist in art_keys:
        var guest=artist=="seraphina"
        var entry=screen.instantiate()
        wallet.selected_character="res://Textures/Player/"+artist+"_sprite.png"
        wallet.selected_level="res://Symphony/cast1.tscn"
        if guest:set_meta("requiem_entry",true)
        root.add_child(entry)
        assert(entry._get_character_name()==artist)
        assert(entry.background.texture.get_width()>1200)
        assert(not seen.has(entry.picked))
        seen[entry.picked]=true
        print("Portrait ",artist," -> ",entry.picked)
        assert(wallet.selected_level=="res://Symphony/cast1.tscn")
        while not entry.ready_to_continue:await process_frame
        assert(entry.loaded_scene.resource_path==("res://Symphony/hall.tscn" if guest else wallet.selected_level))
        if not guest:
            entry.free()
        else:
            current_scene=entry
            if entry.Setlist.tracks().size()>0:
                assert(entry.opener and entry.opener.playing)
                opener_id=entry.opener.get_instance_id()
            wallet.selected_level=old_stage
            wallet.selected_character=old_key
            entry._transition_to_level()
            while not current_scene or current_scene==entry:await process_frame
    assert(seen.size()==13)
    var stage=current_scene
    assert(stage.scene_file_path=="res://Symphony/hall.tscn")
    if stage.playlist.size()>0:
        assert(stage.music.get_instance_id()==opener_id and stage.current==0)
        if stage.playlist[0].begins_with("res://"):
            assert(stage.playlist[0].ends_with("No Salvation.bin"))
            assert(absf(stage.music.stream.get_length()-263.712)<1.0)
        print("Setlist handoff PASS")
    await process_frame
    await process_frame
    paused=false
    var hero=stage.hero
    var sp=stage.get_node("EnemySpawner")
    print("HALL ",stage.pit.normal.connected," ",stage.pit.heavy.connected)
    assert(stage.pit.normal.connected and stage.pit.heavy.connected)
    assert(hero.has_meta("pit") and wallet.career!=host)
    assert(hero.sprite.texture is AtlasTexture and hero.sprite.texture.atlas==stage.Art.sheet("lead"))
    hero.debug_god_mode=true
    for i in 16: assert(stage.Art.frame("cast",i).get_width()>200)
    sp.timer.stop()
    for i in 3:
        sp._on_timer_timeout()
    await process_frame
    assert(get_node_count_in_group("enemy")>0)
    var target=get_first_node_in_group("enemy")
    target.hp=200
    target.global_position=hero.global_position+Vector2(28,0)
    stage.cooldown=0
    stage._physics_process(0.05)
    assert(target.hp<200)
    var health=hero.hp
    hero.debug_god_mode=false
    stage.mark(hero.global_position,0.01,26,0)
    stage._physics_process(0.02)
    assert(hero.hp<health)
    hero.debug_god_mode=true
    print("ARIA AND HAZARD PASS")
    hero.experience_level=18
    stage._physics_process(0.016)
    stage.choir()
    assert(stage.rank==4 and not stage.evolved)
    for n in 4: hero.upgrade_character("tome"+str(n+1))
    assert(not stage.evolved)
    for i in 4:
        var gate=sp.MINIBOSS_TIMES[i]
        sp.time=gate-1
        sp._on_timer_timeout()
        var mini=null
        for enemy in get_nodes_in_group("enemy"):
            if enemy.has_meta("case_gate") and enemy.get_meta("case_gate")==gate: mini=enemy
        assert(mini and mini.kind==14+i)
        await process_frame
        mini.death()
        await process_frame
        if i==0:
            paused=false
            assert(hero.cases.drops.size()>0)
            hero.cases.show_rewards(hero.cases.drops.front())
            hero.cases.choose("food")
            assert(stage.evolved)
    sp.time=1179
    sp._on_timer_timeout()
    var final=get_first_node_in_group("boss")
    assert(final and final.kind==18)
    for hp in [1.0,0.5,0.2]:
        final.hp=int(final.top_hp*hp)
        final._physics_process(0.016)
        stage.attack_cast(final,18,final.phase,0)
    assert(final.phase==3 and stage.traps.size()>0 and stage.shots.size()>0)
    for i in 5: await process_frame
    if stage.playlist.size():
        for i in stage.playlist.size():
            stage.change_track(i)
            print("Setlist ",stage.playlist[i].get_file()," ",stage.music.stream.get_length())
            assert(stage.music.stream and stage.music.stream.get_length()>0 and stage.current==i)
    final.death()
    await process_frame
    assert(hero.lblResult.text=="The choir is free")
    print("BOSS PASS")
    paused=false
    current_scene=null
    stage.queue_free()
    await process_frame
    await process_frame
    assert(not wallet.has_node("RequiemOverture"))
    assert(wallet.career==host and JSON.stringify(host.data)==initial)
    await create_timer(0.65,true,false,true).timeout
    print("PASS REQUIEM")
    quit()
