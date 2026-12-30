extends "res://Tests/garage.gd"
const Rig = preload("res://Guitars/rig.gd")
const Vault = preload("res://Guitars/vault.gd")
class Dummy extends Node2D:
    var hp := 50000000
    var _is_charmed:=false
    func _on_hurt_box_hurt(n,_a,_b,_c): hp-=n
    func _apply_status_effect(_e,_t,_args): pass

func musician():
    var h=CharacterBody2D.new()
    root.add_child(h)
    h.set_script(load("res://Player/player.gd"))
    h.set_physics_process(false)
    h.ascensions.name="Ascensions"
    h.add_child(h.ascensions)
    h.ascensions.set_physics_process(false)
    h.add_child(h.cases)
    h.healthBar=ProgressBar.new()
    h.add_child(h.healthBar)
    h.guitars=Rig.new()
    h.add_child(h.guitars)
    h.guitars.first=false
    h.guitars.set_physics_process(false)
    return h

func key(code):
    var ev=InputEventKey.new()
    ev.keycode=code
    ev.pressed=true
    root.push_input(ev)
    ev.pressed=false
    root.push_input(ev)

func run():
    var w=root.get_node("Global")
    var c=w.career
    assert(c.data.guitars.size()==3 and Rig.LIST.size()==28)
    var titles={}
    for n in 28:
        var t=Rig.LIST[n][0]
        assert(not titles.has(t) and Rig.icon(n).get_width()>100)
        titles[t]=true
    for i in 12:
        var name_id=P.BAND[i]
        assert(Vault.Band.SIGNATURE[i]==Rig.LIST[i+8][0])
        var row=c.blank().totals
        row.kills=5999
        c.data.performers[name_id+"_sprite.png"]=row
    assert(c.save() and c.data.guitars.size()==3)
    for r in c.data.performers.values(): r.kills=6000
    assert(c.save() and c.data.guitars.size()==15)
    # Simulate an R5 save with earned entitlements and no R6 ownership.
    for j in 2:
        c.data.erase("fragments")
        c.data.guitars=Profile.START.duplicate()
        c.data.revision+=1
        var body=JSON.stringify(c.data)
        assert(c.write_text(c.path(j),JSON.stringify({"version":1,"body":body,"checksum":body.sha256_text()})))
    assert(c.load_slot("Fresh",w.META_UPGRADES) and c.data.guitars.size()==15)
    for act in 4:
        for route in P.ROUTES:
            var stage=route[act]
            var i=P.stops().find(stage)
            assert(P.venues(c.data)[stage].ready)
            assert(c.begin(stage,"axel_sprite.png"))
            var hero=musician()
            var g=hero.guitars
            hero.time=Vault.when(i)-1
            g._physics_process(0.1)
            assert(not g.tape_active)
            hero.time+=1
            g._physics_process(0.1)
            assert(g.tape_active)
            hero.position=g.tape
            g._physics_process(0.1)
            assert(stage in c.data.fragments and not Vault.collect(c,stage))
            for j in 3: assert((Rig.LIST[25+j][0] in c.data.guitars)==(c.data.fragments.size()>=[3,6,12][j]))
            if i==0:
                hero.experience_level=15
                g._physics_process(0.1)
                g.claimed(7)
                g.claimed("food")
                g.claimed(19)
            if i==4: g.claimed(20)
            if i==8:
                assert("Apocalypse Engine" not in c.data.guitars)
                g.claimed(21)
            for n in 2000: g.slain()
            for gate in [300,600,900,1080]: c.miniboss(gate)
            assert(c.finish("win"))
            hero.free()
    assert(c.load_slot("Fresh",w.META_UPGRADES))
    assert(c.data.guitars.size()==28 and c.data.fragments.size()==12)
    for t in titles: assert(c.data.guitars.count(t)==1,t)
    change_scene_to_file(w.GARAGE)
    await frames()
    var room=current_scene
    for i in 28:
        room.index=i
        room.show_page("rack")
        check_layout(room)
    room.open_lore()
    check_layout(room)
    room.back()
    assert(room.page=="rack" and room.index==27)
    check_opener()
    var h=musician()
    var g=h.guitars
    g.menu.open_rack()
    for i in 4:
        assert(g.menu.page()==i)
        key(KEY_E)
    key(KEY_Q)
    assert(g.menu.selected==20)
    for i in 7: key(KEY_RIGHT)
    assert(g.menu.selected==27)
    h.opening_waits=true
    h.opening=["mosh1"]
    key(KEY_ENTER)
    assert(h.silent_run and h.opening.is_empty() and g.vow and not paused)
    for n in 15:
        var pick=h.get_random_item()
        if pick==null: break
        assert(preload("res://Utility/upgrade_db.gd").UPGRADES[pick].type!="weapon")
    var enemies=[]
    for i in 96:
        var e=Dummy.new()
        root.add_child(e)
        e.add_to_group("enemy")
        e.position=Vector2(34+i,20)
        enemies.append(e)
    var victim=enemies[0]
    var before=victim.hp
    g._physics_process(0.05)
    assert(victim.hp<before)
    g.claimed("food")
    assert(g.equip(25) and h.hp==1 and h.maxhp==1)
    h.maxhp=99
    h.heal(99)
    assert(h.hp==1 and h.maxhp==1 and g.block())
    g.claimed("food")
    assert(not g.equip(7))
    g.claimed("food")
    assert(g.equip(7))
    g.grace=0
    h._on_hurt_box_hurt(150,Vector2.ZERO,0)
    assert(h.hp==1 and g.revived and g.grace==4.0)
    h.free()
    var combos=0
    for i in 28:
        for j in range(i+1,28):
            h=musician()
            g=h.guitars
            assert(g.slots==1 and g.equipped.is_empty() and g.equip(i))
            assert(not g.equip(j))
            g.claimed("food")
            assert(g.equip(j) and not g.equip(i))
            for k in 18: g.slain()
            h.experience_level+=1
            for k in 4:
                h.position+=Vector2(37,0)
                g._physics_process(0.5)
            assert(g.sparks.size()<=32 and g.delays.size()<=6 and h.hp>0)
            h.free()
            combos+=1
        await frames(1)
    assert(combos==378)
    for trio in [[22,24,26],[25,23,7],[0,19,8],[12,16,6],[14,20,21]]:
        h=musician()
        g=h.guitars
        g.slots=3
        for id in trio: assert(g.equip(id))
        assert(not g.equip(1))
        h.ascensions.active=[6]
        h.ascensions._physics_process(0.1)
        if 24 in trio:
            assert(g.echo==[6,6])
            g._physics_process(0.4)
            assert(g.echo.is_empty() and g.echo_lock>0 and h.ascensions.jobs.size()==3)
            g.repeat_original(6,6)
            assert(g.echo.is_empty())
        for n in 240:
            h.position.x=sin(n*0.2)*90
            g._physics_process(0.1)
            h.ascensions._physics_process(0.1)
            assert(g.sparks.size()<=32 and g.delays.size()<=6 and g.marks.size()<=9 and h.hp>0)
        h.free()
    for e in enemies: e.free()
    print("INSTRUMENTS_PASS 28 owned, 12 tapes, 378 pairs, 5 trios vs 96 enemies, one HP, echo, silence, migration")
    quit()

func check_opener():
    var hero=musician()
    for prop in hero.get_property_list():
        if prop.name.ends_with("Timer") and prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
            var timer=Timer.new()
            hero.set(prop.name,timer)
            hero.add_child(timer)
    for prop in ["collectedWeapons","collectedUpgrades","upgradeOptions","levelPanel","expBar"]:
        var node=ProgressBar.new() if prop=="expBar" else Control.new()
        hero.set(prop,node)
        hero.add_child(node)
    hero.itemContainer=load("res://Player/GUI/item_container.tscn")
    hero.opening=["mosh1"]
    hero.opening_waits=true
    hero.guitars.menu.open_rack()
    key(KEY_ENTER)
    assert(hero.collected_upgrades==["mosh1"] and hero.mosh_level==1)
    hero.guitars.menu.open_rack()
    key(KEY_ESCAPE)
    assert(hero.collected_upgrades.size()==1)
    hero.free()
