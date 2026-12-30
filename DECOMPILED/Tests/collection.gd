extends "res://Tests/garage.gd"
const A = preload("res://Career/collection.gd")
const Book = preload("res://Ascension/catalog.gd")
class Mob extends Node2D:
    var hp = 17
    var enemy_damage = 3
    var movement_speed = 12.5
    var experience = 1
    var _drop_xp_chance = 1.0

func run():
    var w=root.get_node("Global")
    var c=w.career
    var a=c.data.collection
    assert(A.balance(a)==0 and not A.transaction(c,"paint",1))
    for i in 12:
        var file=FileAccess.get_file_as_string("res://World/"+P.stops()[i]+".tscn")
        for path in A.TRACKS[i]: assert(file.contains(path))
        for n in range(1,19): assert(file.contains("res://Enemy/"+A.enemy_id(i,n)+".tscn"))
    for route in P.ROUTES:
        for j in 4:
            var stage=route[j]
            assert(P.venues(c.data)[stage].ready)
            assert(c.begin(stage,"axel"))
            for k in P.TARGETS[j][0]: c.slain()
            c.finish("loss")
            assert(P.road(c.data,stage).count==1)
            if j<3: assert(not P.venues(c.data)[route[j+1]].ready)
            c.begin(stage,"axel")
            c.reached(P.TARGETS[j][1])
            c.finish("quit")
            assert(P.road(c.data,stage).count==2 and c.data.last.road_new)
            assert(not c.data.tour.has(stage) and not c.D.allowed(c.data,stage,1,true))
    assert(c.data.tour.is_empty() and w.meta_upgrades.get("meta_power",0)==0)
    var other=Profile.new()
    assert(other.load_slot("Fresh",w.META_UPGRADES,"user://free"))
    other.begin("level3","axel",true)
    other.tick(480)
    other.reached(22)
    other.finish("loss")
    assert(not P.venues(other.data).world.ready and A.balance(other.data.collection)==0)
    other.begin("level3","axel")
    other.tick(180)
    other.reached(5)
    other.finish("loss")
    assert(P.venues(other.data).world.ready and other.data.collection.completed==1)
    var money=A.balance(a)
    assert(A.transaction(c,"paint",1) and A.balance(a)==money-4)
    assert(A.transaction(c,"paint",1) and A.balance(a)==money-4)
    for i in 30: assert(A.transaction(c,"replace",i%3) and A.valid(a))
    assert(c.begin("level3","axel") and not A.transaction(c,"replace",0))
    var sp=Node2D.new()
    root.add_child(sp)
    sp.set_script(load("res://Utility/enemy_spawner.gd"))
    sp.set_physics_process(false)
    sp.opener=true
    for sec in [0,150,300]:
        var target=Mob.new()
        target.hp=100
        target.enemy_damage=100
        sp.apply_enemy_scaling(target,sec)
        assert(target.enemy_damage==[80,123,175][int(sec/150)])
        target.free()
    var enemy=Mob.new()
    enemy.scene_file_path="res://Enemy/enemy1.tscn"
    sp._remember_enemy(enemy)
    enemy.hp=4
    sp._remember_enemy(enemy)
    await frames()
    assert(a.seen.enemy1.hp==17)
    enemy.free()
    sp.free()
    for id in 26:
        c.ascended(id)
    var total=A.balance(a)
    for id in 26: c.ascended(id)
    assert(total==A.balance(a))
    c.finish("win")
    var saved=A.balance(a)
    assert(c.load_slot("Fresh",w.META_UPGRADES) and A.balance(c.data.collection)==saved)
    assert(c.data.collection.seen.enemy1.hp==17)
    var old=c.data.duplicate(true)
    old.erase("collection")
    A.init(old)
    var legacy=A.balance(old.collection)
    A.init(old)
    assert(legacy==A.balance(old.collection) and old.collection.stamps.has("medal.4.0"))
    change_scene_to_file(w.GARAGE)
    await frames()
    var room=current_scene
    await click(room.buttons[-1])
    assert(room.page=="collection")
    for tab in 6:
        for i in [26,12,18,36,1,6][tab]:
            room.cabinet.move_to(tab,i,tab)
            check_layout(room)
            if i%6==0: await frames(1)
    room.cabinet.move_to(3,0,3)
    room.cabinet.play()
    if ResourceLoader.exists(A.TRACKS[0][0]):
        assert(room.cabinet.playing==0 and room.cabinet.deck.playing)
        room.cabinet.play()
        assert(room.cabinet.deck.stream_paused)
        room.cabinet.play()
        assert(not room.cabinet.deck.stream_paused)
    else:
        assert(room.cabinet.playing==-1 and room.cabinet.error!="")
    room.cabinet.move_to(4,0,4)
    assert(not room.cabinet.deck.playing and not room.music.stream_paused)
    var job = room.d.collection.jobs[0]
    await click(room.buttons[6])
    assert(job!=room.d.collection.jobs[0])
    await pad("ui_cancel")
    assert(room.page=="")
    await choices()
    print("COLLECTION_PASS 12 road passes, 36 track paths, 216 enemies, 26 recipes, contracts, purchases, migration, controls")
    quit()

class Card extends Panel:
    var item := ""
    func set_item_value(k): item=k

func choices():
    var hero=CharacterBody2D.new()
    root.add_child(hero)
    hero.set_script(load("res://Player/player.gd"))
    hero.set_physics_process(false)
    hero.ascensions.name="Ascensions"
    hero.add_child(hero.ascensions)
    hero.add_child(hero.cases)
    hero.levelPanel=Panel.new()
    hero.add_child(hero.levelPanel)
    hero.upgradeOptions=VBoxContainer.new()
    hero.levelPanel.add_child(hero.upgradeOptions)
    hero.expBar=ProgressBar.new()
    hero.add_child(hero.expBar)
    hero.itemOptions=PackedScene.new()
    var card=Card.new()
    assert(hero.itemOptions.pack(card)==OK)
    card.free()
    hero._draw_choices()
    var previous=hero.upgrade_options.duplicate()
    assert(previous.size()==3)
    hero._choice_action(0)
    assert(hero.rolls_left==0)
    for key in previous: assert(key not in hero.upgrade_options)
    var selected=hero.upgrade_options[0]
    hero._choice_action(1)
    hero.upgrade_character(selected)
    assert(hero.bans_left==0 and hero.banned.has(hero._base_name(selected)))
    assert(selected not in hero.upgrade_options)
    hero._choice_action(2)
    assert(hero.skips_left==0 and hero.collected_upgrades.is_empty() and not paused)
    await frames()
    hero.free()
