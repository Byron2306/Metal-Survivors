extends SceneTree
class Projectile extends Node2D:
    var level = 1
    var angle = 0
    var orbit_radius = 0

class Stage extends Node:
    var timer = Timer.new()
    var time := 1
    var boss_spawned := false
    signal changetime(t)

func _initialize():
    run.call_deferred()

func run():
    root.content_scale_size = Vector2i(640,360)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var hero = CharacterBody2D.new()
    root.add_child(hero)
    hero.set_script(load("res://Player/player.gd"))
    hero.set_physics_process(false)
    hero.process_mode = Node.PROCESS_MODE_ALWAYS
    for prop in hero.get_property_list():
        if prop.name.ends_with("Timer") and prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
            var timer = Timer.new()
            hero.set(prop.name,timer)
            hero.add_child(timer)
    for prop in ["gui_node","collectedWeapons","collectedUpgrades"]:
        var node = Control.new()
        hero.set(prop,node)
        hero.add_child(node)
    hero.gui_node.size = Vector2(640,360)
    hero.grab_collision = CollisionShape2D.new()
    hero.grab_collision.shape = CircleShape2D.new()
    hero.add_child(hero.grab_collision)
    hero.healthBar = ProgressBar.new()
    hero.add_child(hero.healthBar)
    hero.javelinBase = Node2D.new()
    hero.add_child(hero.javelinBase)
    hero.itemContainer = load("res://Player/GUI/item_container.tscn")
    hero.ascensions.name = "Ascensions"
    hero.add_child(hero.ascensions)
    hero.add_child(hero.cases)
    var packed = PackedScene.new()
    var projectile = Projectile.new()
    packed.pack(projectile)
    projectile.free()
    hero.javelin = packed
    hero.metalSpike = packed
    hero.galdr_chant_scene = packed
    var key = InputEventKey.new()
    key.keycode = KEY_F3
    key.pressed = true
    hero._mount_run_editor()
    await process_frame
    await process_frame
    var point = hero.editor_button.get_global_rect().get_center()
    assert(root.get_visible_rect().has_point(point))
    root.push_input(key)
    assert(paused and hero.debug_menu.visible)
    key.echo = true
    root.push_input(key)
    assert(paused)
    key.echo = false
    key.keycode = KEY_I
    root.push_input(key)
    assert(not paused)
    key.keycode = KEY_NONE
    key.physical_keycode = KEY_F3
    root.push_input(key)
    assert(paused)
    key.physical_keycode = KEY_NONE
    key.keycode = KEY_ESCAPE
    root.push_input(key)
    assert(not paused)
    await process_frame
    for down in [true,false]:
        var click = InputEventMouseButton.new()
        click.position = point
        click.button_index = MOUSE_BUTTON_LEFT
        click.pressed = down
        root.push_input(click,true)
    key.keycode = KEY_F3
    var ui = hero.debug_menu
    assert(paused and ui.visible)
    await process_frame
    await process_frame
    print("Panel ",ui.size," scroll ",ui.scroll.size," min ",ui.scroll.get_parent().get_combined_minimum_size())
    assert(ui.scroll.size.y > 100 and ui.scroll.size.x <= 640)
    ui.god.button_pressed = true
    var life = hero.hp
    hero._on_hurt_box_hurt(200,0,0)
    assert(hero.hp == life)
    var count = 0
    for category in ["weapon","upgrade"]:
        ui.switch(category)
        for base in ui.rows:
            var max_rank = ui.rows[base].size()-1
            for n in [max_rank,1,max_rank,0]:
                ui.rows[base][n].pressed.emit()
                assert(paused and hero.run_editor.rank_of(hero,base)==n)
                assert(hero.collected_upgrades.size()==n)
                if category=="weapon":
                    var prefix = preload("res://Ascension/catalog.gd").KEYS.get(base,base)
                    assert(hero.get(prefix+"_level")==n)
                if n==0:
                    for field in hero.run_editor.initial[base]:
                        if not field.ends_with("Timer"):
                            assert(hero.get(field)==hero.run_editor.initial[base][field])
            count += 1
    assert(count==31)
    for base in ["armor","speed","tome","scroll","ring","iron_will","xp_booster"]:
        ui.edit(base,1)
    assert(hero.collectedUpgrades.get_child_count()==6 and hero.run_editor.rank_of(hero,"xp_booster")==0)
    ui.edit("speed",0)
    ui.edit("xp_booster",4)
    assert(hero.run_editor.rank_of(hero,"xp_booster")==4)
    var sp = Stage.new()
    root.add_child(sp)
    sp.add_child(sp.timer)
    sp.add_to_group("enemy_spawner")
    sp.changetime.connect(func(t): hero.time = t)
    ui.jump()
    assert(hero.time==1170 and sp.time==1170 and not sp.timer.is_stopped())
    sp.time = 1179
    ui.jump()
    assert(sp.time==1179)
    sp.boss_spawned = true
    sp.time = 1180
    ui.jump()
    assert(sp.time==1180)
    root.push_input(key)
    assert(not paused and not ui.visible)
    print("EDITOR_INPUT_PASS F3 I physical Escape click")
    print("RUN_EDITOR_PASS 31 items, slot limits, god mode, clock, pause")
    quit()
