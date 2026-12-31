extends SceneTree
func _initialize():call_deferred("run")
func code(card,key):
    for j in 3:
        var e=InputEventKey.new()
        e.keycode=key
        e.pressed=true
        card._input(e)
func run():
    var w=root.get_node("Global")
    var card=load("res://Career/pass.gd").new()
    card.title=true
    root.add_child(card)
    var cabinet=load("res://Career/cabinet.gd").new()
    var entry={}
    cabinet.preview_entry("black14",entry)
    assert(entry.has("hp"))
    cabinet.deck.free()
    var start=w.gold
    code(card,KEY_KP_6)
    assert(w.triple_rack and card.details.visible)
    var shortcut=InputEventKey.new()
    shortcut.keycode=KEY_F10
    shortcut.pressed=true
    card._input(shortcut)
    assert(w.career.root=="user://all_access/")
    code(card,KEY_9)
    var c=w.career
    assert(c.root=="user://all_access/" and c.valid(c.data) and c.Encore.unlocked(c))
    assert(c.data.fragments.size()==12 and c.data.discoveries.size()==26 and c.data.guitars.size()>=29 and c.data.endings.size()==2)
    for id in c.Progress.BAND:assert(c.Crew.kit(c.data,id).level==10)
    for k in w.META_UPGRADES:assert(w.meta_upgrades[k]==w.META_UPGRADES[k].max_level)
    for st in c.Progress.stops():assert(c.D.medal(c.data,st)==3)
    code(card,KEY_0)
    assert(w.gold==start and w.career.slot==w.regular_slot and not w.triple_rack)
    code(card,KEY_6)
    assert(w.triple_rack and w.career.root=="user://")
    var hotkey=InputEventKey.new()
    hotkey.keycode=KEY_F10
    hotkey.pressed=true
    card._input(hotkey)
    assert(w.career.root=="user://all_access/")
    code(card,KEY_9)
    assert(w.career.root=="user://all_access/")
    print("UNLOCK_PASS ",w.career.data.collection.seen.size()," bestiary")
    card.free()
    w.free_play=true
    w.selected_level="res://Symphony/hall.tscn"
    w.selected_character="res://Symphony/seraphina_sprite.png"
    var stage=load(w.selected_level).instantiate()
    root.add_child(stage)
    current_scene=stage
    for i in 4:await process_frame
    var h=stage.get_node("Player")
    paused=false
    h._show_debug_menu()
    var menu=h.debug_menu
    menu.switch("evo")
    assert(menu.list.get_child_count()==20)
    menu.grant(26)
    assert(stage.evolved)
    menu.grant(16)
    assert(16 in h.ascensions.active)
    menu.switch("union")
    assert(menu.list.get_child_count()==7)
    menu.grant(19)
    assert(19 in h.ascensions.active and 16 not in h.ascensions.active)
    menu.grant(20)
    assert(20 in h.ascensions.active)
    var count=h.collectedWeapons.get_child_count()
    menu.grant(20)
    assert(count==h.collectedWeapons.get_child_count())
    for i in [21,22,23,24]:menu.grant(i)
    assert(h.ascensions.active.size()==6 and h._owned_bases_count(h.collectedWeapons)==6)
    var before=h.ascensions.spent.duplicate()
    menu.grant(25)
    assert(h.ascensions.spent==before)
    menu.close()
    for pair in [["speed",4],["armor",4],["iron_will",5],["tome",4],["scroll",4],["ring",1]]:
        h.run_editor.set_rank(h,pair[0],pair[1])
    h.levelup()
    assert(h.upgrade_options==["ring2"])
    h._choice_action(0)
    assert(h.upgrade_options==["ring2"])
    h.upgrade_character("galdr2")
    assert(h.upgrade_options==["ring2"] and paused)
    h.upgradeOptions.get_child(0).selected_upgrade.emit("ring2")
    assert(not paused and "ring2" in h.collected_upgrades)
    h.hp=h.maxhp
    h.collected_experience=h.calculate_experiencecap()
    h.levelup()
    for j in 2:
        assert(paused and h.upgradeOptions.get_child_count()==1)
        var reward=h.upgradeOptions.get_child(0)
        assert(reward.item=="food")
        reward.selected_upgrade.emit(reward.item)
    assert(not paused and not h.levelPanel.visible and h.ascensions.spent==before)
    print("LEVEL_PASS six unions, last passive, reroll, stale choice, two full HP rewards")
    stage.free()
    w.career.finish("quit")
    for batch in [[0,1,2,3,4,5],[6,7,8,9,10,11],[12,13,14,15,16,17],[18,25]]:
        w.free_play=true
        stage=load(w.selected_level).instantiate()
        root.add_child(stage)
        current_scene=stage
        for i in 4:await process_frame
        h=stage.get_node("Player")
        paused=false
        h._show_debug_menu()
        menu=h.debug_menu
        for id in batch:
            menu.grant(id)
            assert(id in h.ascensions.active)
        menu.close()
        while h.get_random_item()!=null:
            var pick=h.upgrade_options.back()
            assert(not h.ascensions.spent.has(h._base_name(pick)))
        h._clear_choices()
        stage.free()
        w.career.finish("quit")
    var room=load("res://Career/garage.gd").new()
    root.add_child(room)
    room.show_page("")
    var selector=room.sheet.get_node("WeaponLimit")
    for n in [1,2,3,4,5,6,0,1]:
        selector.pressed.emit()
        assert(get_meta("weapon_limit")==n)
    room.free()
    for who in ["seraphina","doug"]:
        w.free_play=true
        w.selected_character="res://Symphony/seraphina_sprite.png" if who=="seraphina" else "res://Textures/Player/doug_sprite.png"
        stage=load(w.selected_level).instantiate()
        root.add_child(stage)
        current_scene=stage
        for i in 4:await process_frame
        h=stage.get_node("Player")
        h.begin_set(false)
        paused=false
        assert(h.weapon_limit==1)
        assert(h._owned_bases_count(h.collectedWeapons)==int(who=="doug"))
        h.run_editor.set_rank(h,"beer",1)
        h.run_editor.special(h,0)
        assert("beer1" not in h.collected_upgrades and h.ascensions.active.is_empty())
        var pool=[]
        while h.get_random_item()!=null:pool.append(h.upgrade_options.back())
        for key in pool:
            if root.get_node("UpgradeDb").UPGRADES[key].type=="weapon":assert(key=="pentagram2" and who=="doug")
        assert("speed1" in pool)
        h._clear_choices()
        if who=="doug":
            assert("pentagram2" in pool and "bone_smash1" not in h.collected_upgrades)
            h.run_editor.set_rank(h,"pentagram",4)
            h.run_editor.set_rank(h,"blood_oath",5)
            assert(h.ascensions.ascend(7))
            assert(h.run_editor.special(h,20).begins_with("Equipped"))
            assert(h._owned_bases_count(h.collectedWeapons)==1)
        h._show_debug_menu()
        h.debug_menu.cap_button.pressed.emit()
        assert(h.weapon_limit==2 and get_meta("weapon_limit")==1)
        h.debug_menu.close()
        stage.free()
        w.career.finish("quit")
    print("SOLO_PASS Garage 1-6, dual starter, Aria, passive, evolution, union, editor")
    print("EDITOR_PASS 19 evolutions, 7 unions, Dies Irae and slot limits")
    for i in 48:
        await process_frame
        OS.delay_msec(12)
    quit()
