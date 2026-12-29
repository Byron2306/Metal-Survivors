extends SceneTree
const Profile = preload("res://Career/profile.gd")
func _initialize():
    var scratch := OS.get_environment("METAL_TEST_PROFILE")
    if scratch.is_empty() or not OS.get_user_data_dir().begins_with(scratch+"/") or not OS.is_debug_build():
        quit(2)
        return
    create_timer(15,true).timeout.connect(func():quit(1))
    run.call_deferred()

func run():
    var w = root.get_node("Global")
    var limits = w.META_UPGRADES
    var p = Profile.new()
    assert(w.career.slot=="Fresh" and w.gold==0)
    for folder in ["partial","full","broken"]:
        var base = "user://"+folder
        DirAccess.make_dir_recursive_absolute(base)
        var wallet = JSON.stringify({"gold":5678,"meta_upgrades":{"meta_armor":2}})
        assert(p.write_text(base+"/meta_progression.save","bad" if folder=="broken" else wallet))
        if folder!="partial":
            assert(p.write_text(base+"/guitar_vault.cfg",'[guitars]\nBloodletter=true\n"Grave Choir"=true\n'))
        var ok = p.load_slot("Imported",limits,base)
        if folder=="broken":
            assert(not ok and p.locked and not p.save())
            continue
        assert(ok and p.data.gold==5678 and p.data.meta_upgrades.meta_armor==2)
        assert(FileAccess.get_file_as_string(base+"/career_v1/original-meta_progression.save")==wallet)
        if folder=="full":
            assert("Grave Choir" in p.data.guitars and p.data.guitars.size()==5)
            assert(FileAccess.get_file_as_bytes(base+"/career_v1/original-guitar_vault.cfg")==FileAccess.get_file_as_bytes(base+"/guitar_vault.cfg"))
        var copy = p.data.duplicate(true)
        assert(p.write_text(p.last_path,"damaged"))
        assert(p.load_slot("Imported",limits,base))
        assert(p.data.gold==copy.gold and p.data.meta_upgrades==copy.meta_upgrades and p.data.guitars==copy.guitars)
        assert(p.write_text(p.last_path+".tmp","partial"))
        assert(p.load_slot("Imported",limits,base))
        assert(p.write_text(p.path(1),'{"version":2}'))
        assert(not p.load_slot("Imported",limits,base) and p.locked)
    assert(p.load_slot("Fresh",limits,"user://runs"))
    for i in p.GATES.size():
        p.data.fame = p.GATES[i]
        assert(p.rank()==i+1)
        if i:
            p.data.fame -= 1
            assert(p.rank()==i)
    p.data.fame = 0
    for outcome in ["win","loss","quit","win","interrupted"]:
        p.begin("level3","axel")
        p.tick(1180)
        p.tick(300)
        for i in 1000:
            p.slain()
        for t in [300,600,900,1080,300]:
            p.miniboss(t)
        p.ascended(0)
        p.ascended(1)
        if outcome!="interrupted":
            assert(p.finish(outcome) and not p.finish(outcome))
        for i in 2:
            assert(p.load_slot("Fresh",limits,"user://runs"))
            assert(p.data.last.outcome==outcome and p.data.last.id==p.data.totals.runs)
            assert(p.data.last.earned==(1500 if p.data.serial==1 else (1000 if outcome=="win" else 690)))
    assert(p.data.fame==4570 and p.data.clears==["level3"] and p.data.performers.axel.kills==5000)
    w.add_gold(5000)
    assert(w.purchase_meta_upgrade("meta_armor"))
    var gold = w.gold
    w.career.begin("world","stryker")
    var hero = CharacterBody2D.new()
    root.add_child(hero)
    hero.set_script(load("res://Player/player.gd"))
    hero.set_physics_process(false)
    hero.ascensions.name = "Ascensions"
    hero.add_child(hero.ascensions)
    hero.add_child(hero.cases)
    hero._on_spawner_changetime(60)
    var rig = load("res://Guitars/rig.gd").new()
    hero.guitars = rig
    hero.add_child(rig)
    for i in 100:
        rig.slain()
    rig.claimed(19)
    assert(w.career.data.fame==120 and "Last Encore" in w.career.data.guitars)
    w.practice()
    assert(w.career.transient)
    w.add_gold(500)
    rig.claimed(2)
    w.career.finish("win")
    w.title_return()
    assert(w.gold==gold and w.get_meta_level("meta_armor")==1 and w.career.data.fame==120 and w.career.data.clears.is_empty())
    assert("Grave Choir" not in w.career.data.guitars)
    var spawner = load("res://Utility/enemy_spawner.gd").new()
    assert(spawner.boss_resource_paths.size()==12 and "res://Enemy/punk18.tscn" in spawner.boss_resource_paths)
    spawner.free()
    hero.deathPanel = Panel.new()
    hero.add_child(hero.deathPanel)
    hero.lblResult = Label.new()
    hero.add_child(hero.lblResult)
    hero.sndLose = AudioStreamPlayer.new()
    hero.sndVictory = AudioStreamPlayer.new()
    hero.add_child(hero.sndLose)
    hero.add_child(hero.sndVictory)
    hero.sndLose.stream = AudioStreamWAV.new()
    hero.sndVictory.stream = AudioStreamWAV.new()
    w.selected_character = ""
    hero.time = 1200
    w.career.begin("level12","axel")
    await hero.death()
    assert(w.career.data.last.outcome=="loss" and w.career.data.clears.is_empty())
    paused = false
    w.career.begin("level12","axel")
    hero._on_boss_defeated()
    hero._on_boss_defeated()
    assert(w.career.data.last.outcome=="win" and w.career.data.fame==1120 and w.career.data.clears==["level12"])
    paused = false
    hero.sndLose.stop()
    hero.sndVictory.stop()
    hero.free()
    var button = load("res://Scripts/debug_gold.gd").new()
    root.add_child(button)
    button._credit()
    assert(w.career.slot=="Sandbox" and w.gold==gold+10000)
    var card = load("res://Career/pass.gd").new()
    card.title=true
    root.add_child(card)
    var key = InputEventKey.new()
    key.pressed=true
    key.keycode=KEY_F7
    card._input(key)
    assert(w.career.rank()==3)
    key.keycode=KEY_F6
    card._input(key)
    assert(w.gold==gold and w.career.slot=="Fresh" and w.career.rank()==2)
    await create_timer(0.35).timeout
    print("CAREER_PASS migration recovery version ranks once win loss quit interruption purchases guitars sandbox")
    quit()
