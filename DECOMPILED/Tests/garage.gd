extends SceneTree
const P = preload("res://Career/progression.gd")
const Profile = preload("res://Career/profile.gd")

func _initialize():
    var scratch := OS.get_environment("METAL_TEST_PROFILE")
    if scratch.is_empty() or not OS.get_user_data_dir().begins_with(scratch+"/") or not OS.is_debug_build():
        quit(2)
        return
    create_timer(24,true).timeout.connect(func():quit(1))
    run.call_deferred()

func frames(n:=3):
    for i in n:
        await process_frame

func click(b):
    for down in [true,false]:
        var e := InputEventMouseButton.new()
        e.button_index = MOUSE_BUTTON_LEFT
        e.position = b.get_global_rect().get_center()
        e.pressed = down
        root.push_input(e,true)
        await process_frame
    await frames()

func pad(action):
    for down in [true,false]:
        var e := InputEventJoypadButton.new()
        e.button_index = {"ui_accept":JOY_BUTTON_A,"ui_cancel":JOY_BUTTON_B,"ui_right":JOY_BUTTON_DPAD_RIGHT,"ui_down":JOY_BUTTON_DPAD_DOWN}[action]
        e.pressed = down
        root.push_input(e)
        await process_frame
    await frames()

func check_layout(room):
    var bounds = Rect2(0,0,640,360)
    for node in room.sheet.get_children():
        if not node is Control:
            continue
        assert(bounds.encloses(node.get_rect()),str(node.name))
        if node is Label and node.autowrap_mode==TextServer.AUTOWRAP_OFF:
            var width = node.get_theme_font("font").get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
            if width > node.size.x+2:
                print("CLIP ",node.text," ",width," / ",node.size.x)

func run():
    var w = root.get_node("Global")
    var p = Profile.new()
    var path = "user://fixture"
    assert(p.load_slot("Fresh",w.META_UPGRADES,path))
    for id in P.BAND:
        for i in 10:
            var row = p.blank().totals
            row.kills = P.XP[i]
            p.data.performers[id+"_sprite.png"] = row
            assert(P.mastery(p.data,id).level==i+1)
    P.evaluate(p.data)
    assert(p.data.mastery_xp.size()==12 and "mastery.stryker.10" in p.data.unlocks)
    p.data = p.blank()
    p.begin("level3","axel_sprite.png")
    p.tick(1180)
    for i in 1000:
        p.slain()
    for gate in [300,600,900,1080]:
        p.miniboss(gate)
    p.ascended(1)
    p.ascended(2)
    assert(p.finish("win"))
    assert(p.data.last.xp==1900 and p.data.fame==1500 and "tour.world" in p.data.unlocks)
    assert(p.accept_contract() and not p.accept_contract())
    p.begin("world","stryker_sprite.png")
    p.miniboss(300)
    p.miniboss(300)
    p.reached(30)
    p.ascended(3)
    p.ascended(19)
    assert(p.finish("loss"))
    assert(p.data.last.earned==375 and p.data.contract=="paid" and p.data.last.xp==350)
    for id in ["jesse","doug","xavier","stryker","laurelei"]:
        assert(id in p.data.unlocks)
    for i in 2:
        assert(p.load_slot("Fresh",w.META_UPGRADES,path))
        assert(p.data.fame==1875 and p.data.mastery_xp.stryker==350 and not p.accept_contract())
    p.begin("level11","axel_sprite.png",true)
    p.miniboss(300)
    assert(p.finish("win") and not "level11" in p.data.tour and "malcolm" in p.data.unlocks and p.data.last.earned==1075)
    p.begin("level6","axel_sprite.png")
    p.finish("win")
    assert("kyle" in p.data.unlocks and "artie" not in p.data.unlocks)
    p.begin("level12","lucias_sprite.png")
    p.tick(180)
    assert(p.load_slot("Fresh",w.META_UPGRADES,path) and p.data.mastery_xp.lucias==30)
    # Reconstruct both Foundation copies without derived fields.
    for n in 2:
        for k in ["tour","unlocks","mastery_xp"]:
            p.data.erase(k)
        p.data.revision += 1
        var body = JSON.stringify(p.data)
        assert(p.write_text(p.path(n),JSON.stringify({"version":1,"body":body,"checksum":body.sha256_text()})))
    assert(p.load_slot("Fresh",w.META_UPGRADES,path))
    assert(p.data.mastery_xp.stryker==350 and "jesse" in p.data.unlocks)
    assert(w.gig("world",false)==ERR_UNAUTHORIZED)
    assert(w.gig("level2",false)==ERR_UNAUTHORIZED)
    assert(not w.career.accept_contract())
    change_scene_to_file(w.GARAGE)
    await frames()
    var room = current_scene
    assert(room.page=="" and room.buttons[0].has_focus())
    check_layout(room)
    await click(room.buttons[0])
    assert(room.page=="tour" and room.chart.picked==4 and not room.chart.gates.world.ready)
    check_layout(room)
    await pad("ui_cancel")
    assert(room.page=="" and room.buttons[0].has_focus())
    await pad("ui_right")
    assert(room.buttons[1].has_focus())
    await pad("ui_accept")
    assert(room.page=="photo")
    for i in 12:
        room.index=i
        room.show_page("photo")
        check_layout(room)
    assert(room.buttons[2].disabled)
    room.select_artist("artie")
    assert(P.key(w.selected_character)!="artie")
    room.index=3
    room.show_page("photo")
    await click(room.buttons[2])
    assert(P.key(w.selected_character)=="aiden")
    room.station(2)
    for i in 8:
        room.index=i
        room.show_page("rack")
        check_layout(room)
    room.back()
    room.station(4)
    check_layout(room)
    room.show_page("ledger")
    check_layout(room)
    room.back()
    await click(room.buttons[3])
    assert(current_scene.name=="MetaProgression")
    current_scene._on_btn_back_click_end()
    await frames()
    assert(current_scene.buttons[3].has_focus())
    w.career.begin("level3","artie_sprite.png")
    w.career.tick(300)
    w.career.finish("loss")
    w.return_home(true)
    await frames()
    assert(current_scene.page=="report" and current_scene.buttons[0].text=="Retry gig")
    check_layout(current_scene)
    var before = w.career.data.mastery_xp.artie
    w.career.begin("level3","artie_sprite.png")
    w.practice()
    w.career.tick(1200)
    w.career.finish("win")
    w.title_return()
    assert(w.career.data.mastery_xp.artie==before and not "level3" in w.career.data.tour)
    await create_timer(0.4).timeout
    print("GARAGE_PASS 120 mastery levels, legacy XP, contract, recruits, tour, controller actions, mouse, focus, results, sandbox")
    quit()
