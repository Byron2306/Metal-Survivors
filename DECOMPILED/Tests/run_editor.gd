extends SceneTree
class Projectile extends Node2D:
    var level = 1
    var angle = 0
    var orbit_radius = 0

class EmptyWave extends Resource:
    var time_start := 0
    var time_end := 0
    var enemy_num := 0
    var enemy_spawn_delay := 1.0
    var spawn_delay_counter := 0
    var enemy: PackedScene

class Stage extends "res://Utility/enemy_spawner.gd":
    var calls := []
    func _ready():
        add_to_group("enemy_spawner")
    func _spawn_miniboss(gate: int) -> void:
        calls.append(gate)
    func _should_trigger_special_event(_mult: float) -> bool:
        return false
    func _spawn_from_dynamic_pool() -> void:
        pass

func _initialize():
    run.call_deferred()
    create_timer(10.0,true).timeout.connect(_stalled)

func _stalled():
    push_error("Editor test interrupted. See preceding Godot errors.")
    quit(1)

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
    if not (root.get_visible_rect().has_point(point)):
        push_error("Editor check failed: root.get_visible_rect().has_point(point)")
        quit(1)
        return
    root.push_input(key)
    if not (paused and hero.debug_menu.visible):
        push_error("Editor check failed: paused and hero.debug_menu.visible")
        quit(1)
        return
    key.echo = true
    root.push_input(key)
    if not (paused):
        push_error("Editor check failed: paused")
        quit(1)
        return
    key.echo = false
    key.keycode = KEY_I
    root.push_input(key)
    if not (not paused):
        push_error("Editor check failed: not paused")
        quit(1)
        return
    key.keycode = KEY_NONE
    key.physical_keycode = KEY_F3
    root.push_input(key)
    if not (paused):
        push_error("Editor check failed: paused")
        quit(1)
        return
    # The game's ui_cancel binding uses physical Escape.
    key.physical_keycode = KEY_ESCAPE
    key.keycode = KEY_ESCAPE
    root.push_input(key)
    if not (not paused):
        push_error("Editor check failed: not paused")
        quit(1)
        return
    key.physical_keycode = KEY_NONE
    key.keycode = KEY_F3
    root.push_input(key)
    if not (paused):
        push_error("Editor check failed: paused")
        quit(1)
        return
    key.keycode = KEY_ESCAPE
    root.push_input(key)
    if not (not paused):
        push_error("Editor check failed: not paused")
        quit(1)
        return
    await process_frame
    for down in [true,false]:
        var click = InputEventMouseButton.new()
        click.position = point
        click.button_index = MOUSE_BUTTON_LEFT
        click.pressed = down
        root.push_input(click,true)
    key.keycode = KEY_F3
    var ui = hero.debug_menu
    if not (paused and ui.visible):
        push_error("Editor check failed: paused and ui.visible")
        quit(1)
        return
    await process_frame
    await process_frame
    print("Panel ",ui.size," scroll ",ui.scroll.size," min ",ui.scroll.get_parent().get_combined_minimum_size())
    if not (ui.scroll.size.y > 100 and ui.scroll.size.x <= 640):
        push_error("Editor check failed: ui.scroll.size.y > 100 and ui.scroll.size.x <= 640")
        quit(1)
        return
    ui.god.button_pressed = true
    var life = hero.hp
    hero._on_hurt_box_hurt(200,0,0)
    if not (hero.hp == life):
        push_error("Editor check failed: hero.hp == life")
        quit(1)
        return
    var count = 0
    for category in ["weapon","upgrade"]:
        ui.switch(category)
        for base in ui.rows:
            var max_rank = ui.rows[base].size()-1
            for n in [max_rank,1,max_rank,0]:
                ui.rows[base][n].pressed.emit()
                if not (paused and hero.run_editor.rank_of(hero,base)==n):
                    push_error("Editor check failed: paused and hero.run_editor.rank_of(hero,base)==n")
                    quit(1)
                    return
                if not (hero.collected_upgrades.size()==n):
                    push_error("Editor check failed: hero.collected_upgrades.size()==n")
                    quit(1)
                    return
                if category=="weapon":
                    var prefix = preload("res://Ascension/catalog.gd").KEYS.get(base,base)
                    if not (hero.get(prefix+"_level")==n):
                        push_error("Editor check failed: hero.get(prefix+'_level')==n")
                        quit(1)
                        return
                if n==0:
                    for field in hero.run_editor.initial[base]:
                        if not field.ends_with("Timer"):
                            if not (hero.get(field)==hero.run_editor.initial[base][field]):
                                push_error("Editor check failed: hero.get(field)==hero.run_editor.initial[base][field]")
                                quit(1)
                                return
            count += 1
    if not (count==31):
        push_error("Editor check failed: count==31")
        quit(1)
        return
    for base in ["armor","speed","tome","scroll","ring","iron_will","xp_booster"]:
        ui.edit(base,1)
    if not (hero.collectedUpgrades.get_child_count()==6 and hero.run_editor.rank_of(hero,"xp_booster")==0):
        push_error("Editor check failed: hero.collectedUpgrades.get_child_count()==6 and hero.run_editor.rank_of(hero,'xp_booster')==0")
        quit(1)
        return
    ui.edit("speed",0)
    ui.edit("xp_booster",4)
    if not (hero.run_editor.rank_of(hero,"xp_booster")==4):
        push_error("Editor check failed: hero.run_editor.rank_of(hero,'xp_booster')==4")
        quit(1)
        return
    var sp = Stage.new()
    var ticker = Timer.new()
    ticker.name = "Timer"
    sp.add_child(ticker)
    sp.spawns.append(EmptyWave.new())
    root.add_child(sp)
    sp.changetime.connect(func(t): hero.time = t)
    ui.refresh_clock()
    var expected := []
    for gate in [300,600,900,1080]:
        var b = ui.jumps[gate]
        if b.disabled or not root.get_visible_rect().encloses(b.get_global_rect()):
            push_error("Encounter control inaccessible at %s" % gate)
            quit(1)
            return
        for down in [true,false]:
            var press = InputEventMouseButton.new()
            press.position = b.get_global_rect().get_center()
            press.button_index = MOUSE_BUTTON_LEFT
            press.pressed = down
            root.push_input(press,true)
        if sp.time != gate-10 or hero.time != gate-10 or not paused or sp.timer.is_stopped():
            push_error("Wrong countdown at %s" % gate)
            quit(1)
            return
        for tick in 9:
            sp._on_timer_timeout()
        ui.jump(gate)
        if sp.calls != expected or sp.time != gate-1:
            push_error("Early encounter or rewind")
            quit(1)
            return
        sp._on_timer_timeout()
        expected.append(gate)
        ui.jump(gate)
        if sp.calls != expected or not b.disabled or sp.time != gate:
            push_error("Mini-boss gate failed at %s" % gate)
            quit(1)
            return
    print("MINIBOSS_PASS ",sp.calls)
    ui.jumps[1180].pressed.emit()
    if not (hero.time==1170 and sp.time==1170 and not sp.timer.is_stopped()):
        push_error("Editor check failed: hero.time==1170 and sp.time==1170 and not sp.timer.is_stopped()")
        quit(1)
        return
    sp.time = 1179
    ui.jump()
    if not (sp.time==1179):
        push_error("Editor check failed: sp.time==1179")
        quit(1)
        return
    sp.boss_spawned = true
    sp.time = 1180
    ui.jump()
    if not (sp.time==1180):
        push_error("Editor check failed: sp.time==1180")
        quit(1)
        return
    root.push_input(key)
    if not (not paused and not ui.visible):
        push_error("Editor check failed: not paused and not ui.visible")
        quit(1)
        return
    print("EDITOR_INPUT_PASS F3 I physical Escape click")
    print("RUN_EDITOR_PASS 31 items, slot limits, god mode, clock, pause")
    quit()
