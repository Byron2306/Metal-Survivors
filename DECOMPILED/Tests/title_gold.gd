extends SceneTree

func _initialize():
    run.call_deferred()

func run():
    # Never run this purchase test against a player's save.
    var scratch := OS.get_environment("METAL_TEST_PROFILE")
    if scratch.is_empty() or not OS.get_user_data_dir().begins_with(scratch + "/"):
        quit(2)
        return
    var wallet = root.get_node("Global")
    var start = wallet.gold
    change_scene_to_file("res://TitleScreen/menu.tscn")
    await process_frame
    await process_frame
    var panel = current_scene.get_node("DebugGold")
    assert(panel.grant.is_visible_in_tree())
    var key = InputEventKey.new()
    key.keycode = KEY_G
    key.pressed = true
    root.push_input(key)
    key.echo = true
    root.push_input(key)
    assert(wallet.gold == start+10000 and panel.balance.text.ends_with("Saved"))
    await create_timer(1.6).timeout
    key.echo = false
    key.keycode = KEY_NONE
    key.physical_keycode = KEY_G
    root.push_input(key)
    assert(wallet.gold == start+20000)
    var point = panel.grant.get_global_rect().get_center()
    for down in [true,false]:
        var click = InputEventMouseButton.new()
        click.position = point
        click.button_index = MOUSE_BUTTON_LEFT
        click.pressed = down
        root.push_input(click,true)
    assert(wallet.gold == start+30000)
    current_scene._on_btn_upgrade_click_end()
    await process_frame
    await process_frame
    var counter = current_scene.get_node("GoldCounterUI/GoldAmount")
    assert(counter.text == str(start+30000))
    root.push_input(key)
    assert(wallet.gold == start+40000 and counter.text == str(wallet.gold))
    var cost = wallet.get_meta_cost("meta_armor")
    assert(wallet.purchase_meta_upgrade("meta_armor"))
    wallet.gold = 0
    wallet.load_progress()
    assert(wallet.gold == start+40000-cost and counter.text == str(wallet.gold))
    unload_current_scene()
    await create_timer(0.45).timeout
    print("TITLE_GOLD_PASS keyboard physical click upgrade purchase save")
    quit()
