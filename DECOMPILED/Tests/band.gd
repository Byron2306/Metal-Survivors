extends "res://Tests/garage.gd"
const Crew = preload("res://Career/band.gd")
const DB = preload("res://Utility/upgrade_db.gd")

func run():
    var w = root.get_node("Global")
    var c = w.career
    for i in 12:
        var id = P.BAND[i]
        assert(Crew.open(c.data,id)==(i<4))
        assert(Crew.STOCK[i].size()==Crew.ALT[i].size())
        for item in Crew.STOCK[i]+Crew.ALT[i]:
            assert(DB.UPGRADES.has(item),item)
    w.selected_character="res://Textures/Player/artie_sprite.png"
    assert(w.gig("level3",false)==ERR_UNAUTHORIZED)
    w.selected_character="res://Textures/Player/axel_sprite.png"
    change_scene_to_file(w.GARAGE)
    await frames()
    var room = current_scene
    room.station(0)
    await click(room.buttons[-1])
    assert(w.bare_next)
    await click(room.buttons[-1])
    assert(not w.bare_next)
    await click(room.buttons[13])
    assert(room.page=="photo")
    await click(room.buttons[2])
    assert(room.page=="tour")
    room.back()
    w.meta_upgrades={"meta_armor":2,"meta_power":1}
    assert(w.save_progress())
    var h = CharacterBody2D.new()
    root.add_child(h)
    h.set_script(load("res://Player/player.gd"))
    h.set_physics_process(false)
    h.ascensions.name = "Ascensions"
    h.add_child(h.ascensions)
    h.add_child(h.cases)
    h.hp = 70
    h.hp_regen_per_sec = 0.2
    for n in 301: h._regenerate(1.0/60.0)
    assert(h.hp==71)
    h.hp = 0
    h._regenerate(100)
    assert(h.hp==0)
    for outcome in ["quit","loss","interrupted","win"]:
        assert(c.begin("level3","axel_sprite.png",false,0,true))
        h.armor = 0
        h.damage_multiplier = 1.0
        h._apply_meta_upgrades()
        assert(h.armor==0 and h.damage_multiplier==1.0)
        if outcome=="interrupted":
            assert(c.load_slot("Fresh",w.META_UPGRADES))
        else:
            assert(c.finish(outcome))
        assert(c.data.last.outcome==outcome and c.data.last.bare)
        assert(Crew.open(c.data,"artie")==(outcome=="win"))
        h._apply_meta_upgrades()
        assert(h.armor==2 and is_equal_approx(h.damage_multiplier,1.05))
        assert(c.data.meta_upgrades.meta_armor==2)
    assert(c.begin("level12","lucias_sprite.png",true,0,true) and not c.data.run.bare)
    c.finish("quit")
    for stage in ["level6","level12","level5","world","level10","level7","level2","level9","level11"]:
        assert(P.venues(c.data)[stage].ready)
        assert(c.begin(stage,"axel_sprite.png"))
        for k in 4500: c.slain()
        c.reached(30)
        for gate in [300,600,900,1080]: c.miniboss(gate)
        for n in [0,1,2,19]: c.ascended(n)
        c.finish("win")
    for id in P.BAND: assert(Crew.open(c.data,id),id)
    assert("signature.axel" in c.data.unlocks)
    w.return_home()
    await frames()
    room=current_scene
    room.station(1)
    await click(room.buttons[3])
    assert(room.page=="kit")
    for n in 4:
        await click(room.buttons[0])
        assert(Crew.kit(c.data,"axel").look==(n+1)%4)
    await click(room.buttons[1])
    await click(room.buttons[2])
    assert(Crew.kit(c.data,"axel").alt and c.data.kits.axel.job==6)
    assert(c.load_slot("Fresh",w.META_UPGRADES))
    for j in 2:
        c.begin("level3","axel_sprite.png")
        for n in 600: c.slain()
        c.finish("loss")
        assert(c.data.last.get("band_bonus",0)==(200 if j==0 else 0))
    c.data.kits.axel.job=9
    for tier in [0,1,1]:
        var paid = "trial.axel" in c.data.unlocks
        assert(c.begin("level3","axel_sprite.png",false,tier))
        c.finish("win")
        assert(c.data.last.get("band_bonus",0)==(400 if tier==1 and not paid else 0))
    assert(c.load_slot("Fresh",w.META_UPGRADES))
    assert("trial.axel" in c.data.unlocks and c.data.kits.axel.alt)
    w.switch_profile("Sandbox")
    w.return_home()
    await frames()
    room=current_scene
    room.station(1)
    for i in 12:
        room.index=i
        var id = P.BAND[i]
        room.d.preview={}
        room.d.preview[id]=1
        for n in range(1,11):
            var lv = Crew.kit(room.d,id).level
            assert(lv==n)
            room.show_page("kit")
            check_layout(room)
            var field = Crew.STATS[i][0]
            var before = h.get(field)
            Crew.traits(h,id,lv)
            assert((h.get(field)>before)==(lv>=5))
            room.adjust("preview",0)
            if n%5==0: await frames(1)
    var test = w.career
    for i in 12:
        var id = P.BAND[i]
        var stage = P.stops()[Crew.TRIAL[i]]
        test.data.preview[id] = 10
        for n in [6,9]:
            if Crew.token(id,n) in test.data.unlocks: continue
            test.data.kits[id] = {"job":n,"alt":true,"look":3}
            assert(test.begin(stage,id+"_sprite.png",false,2))
            test.tick(1180)
            for gate in [300,600,900,1080]: test.miniboss(gate)
            for j in 1000: test.slain()
            assert(test.finish("win"))
            assert(Crew.token(id,n) in test.data.unlocks and test.data.last.band_bonus==(200 if n==6 else 400))
            assert(test.data.kits[id].job==0)
    assert(test.load_slot("Sandbox",w.META_UPGRADES))
    for id in P.BAND:
        for n in [6,9]: assert(test.data.unlocks.count(Crew.token(id,n))==1)
    h.free()
    print("BAND_PASS 8 recruits, 120 mastery steps, kits, contracts, trials, 4 Bare Bones exits, regeneration")
    quit()
