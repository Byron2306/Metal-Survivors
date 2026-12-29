extends "res://Tests/instruments.gd"

func run():
    var w=root.get_node("Global")
    var original=w.career.slot
    var baseline=w.career.data.guitars.duplicate()
    change_scene_to_file("res://TitleScreen/menu.tscn")
    await frames()
    key(KEY_6)
    key(KEY_6)
    assert(w.career.slot==original and not w.triple_rack)
    key(KEY_6)
    assert(w.career.slot=="Sandbox" and w.triple_rack)
    w.load_progress()
    assert(w.triple_rack)
    var saved=w.career.data.guitars.duplicate()
    var room=load(w.GARAGE).instantiate()
    root.add_child(room)
    room.station(2)
    for i in 28:
        assert(room.index==i)
        var ready=false
        var count=false
        for node in room.sheet.get_children():
            if node is Label:
                if node.text=="Sandbox   /   Ready to equip": ready=true
                if node.text=="28 / 28 available   •   3 slots at start": count=true
        assert(ready and count)
        check_layout(room)
        room.cycle(1,28)
    room.free()
    for i in 28:
        var player=musician()
        player.guitars.menu.open_rack()
        for j in i: key(KEY_RIGHT)
        assert(player.guitars.menu.selected==i)
        key(KEY_ENTER)
        assert(player.guitars.equipped==[i])
        key(KEY_G)
        player.free()
    assert(w.career.data.guitars==saved)
    var h=musician()
    var g=h.guitars
    assert(g.owned.size()==28 and g.slots==3)
    h.opening_waits=true
    g.menu.open_rack()
    key(KEY_LEFT)
    assert(g.menu.selected==27)
    for i in [27,8,0]:
        g.menu.selected=i
        key(KEY_ENTER)
        assert(paused==(i!=0))
    assert(g.equipped==[27,8,0] and h.silent_run and not g.equip(4))
    for i in 3: g.claimed("food")
    assert(g.slots==3 and not g.prompt)
    h.free()
    key(KEY_KP_2)
    key(KEY_KP_8)
    assert(not w.triple_rack)
    h=musician()
    assert(h.guitars.owned.size()==28 and h.guitars.slots==1)
    h.free()
    for i in 3: key(KEY_6)
    h=musician()
    h.guitars.menu.open_rack()
    key(KEY_ENTER)
    key(KEY_G)
    assert(not paused and h.guitars.equipped.size()==1)
    h.free()
    for i in 3: key(KEY_0)
    assert(w.career.slot==original and not w.triple_rack and w.career.data.guitars==baseline)
    h=musician()
    assert(h.guitars.slots==1 and h.guitars.owned.size()==baseline.size())
    h.free()
    print("RIFF_PASS 28 Garage cards, 28 keyboard equips, 666, 28, 000, early close, vow, three-slot limit, career isolation")
    quit()
