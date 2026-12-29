extends SceneTree
class Dummy extends Node2D:
    var hp := 1000000
    var _is_charmed := false
    var _status_effects := {}
    func _on_hurt_box_hurt(n,_d,_k,_w):
        hp -= n
    func _apply_status_effect(kind,_duration,_params):
        if kind=="charm":
            _is_charmed = true
    func kill_by_facemelt(_xp):
        hp = 0

func _initialize():
    run.call_deferred()
    create_timer(20.0,true).timeout.connect(_stalled)

func _stalled():
    push_error("Evolution test interrupted. See preceding Godot errors.")
    quit(1)

func run():
    root.content_scale_size = Vector2i(640,360)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var hero = CharacterBody2D.new()
    root.add_child(hero)
    hero.set_script(load("res://Player/player.gd"))
    hero.set_physics_process(false)
    hero.set_process(false)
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
    hero.add_to_group("player")
    var book=preload("res://Ascension/catalog.gd")
    var enemy=Dummy.new()
    root.add_child(enemy)
    enemy.position=Vector2(60,60)
    enemy.set_meta("case_gate",300)
    enemy.add_to_group("enemy")
    hero.position=Vector2(80,80)
    var fight=hero.ascensions
    fight.set_physics_process(false)
    var pending = {}
    for id in 19:
        var row=book.ROWS[id]
        var base=row[0]
        var key=book.KEYS.get(base,base)
        var level=5 if id==1 else 4
        hero.set(key+"_level",level)
        hero.collected_upgrades.append_array([base+str(level),row[1]])
        var node=null
        var path={1:"galdr_zone",2:"rebellion",7:"pentagram",8:"tornado",10:"bomb_banger",14:"ice_spikes",17:"amp_wave"}.get(id)
        if path:
            node=load("res://Player/Attack/"+path+".tscn").instantiate()
            if "level" in node: node.level=level
            if id==7: hero.pentagram_instance=node
            if id==1:
                hero.galdr_node=Node.new()
                hero.add_child(hero.galdr_node)
            if id==8: hero.add_child(node)
            else: root.add_child(node)
            pending[id] = node
    for id in 19:
        var base = book.ROWS[id][0]
        var key = book.KEYS.get(base,base)
        var node = pending.get(id)
        assert(fight.ascend(id))
        assert(hero.get(key+"_level")==0)
        if node:
            assert(node.is_queued_for_deletion())
            pending.erase(id)
        for other in pending.values():
            assert(other.visible and not other.is_queued_for_deletion())
    await process_frame
    await process_frame
    for id in range(19,26): assert(fight.ascend(id))
    var assets := {}
    for id in 26:
        var tex = book.ART[id]
        assert(tex.get_width() >= 160 and tex.get_height() >= 160)
        assert(book.icon(id).get_size() == Vector2(64,64))
        assets[tex.resource_path] = true
        fight.active=[id]
        fight.jobs.clear()
        fight.fx.clear()
        fight.cooldowns.clear()
        fight.fields.clear()
        fight.spills.clear()
        fight.spent.clear()
        fight.crest_until.clear()
        fight.cabinet.waves.clear()
        var seen=false
        for i in 70:
            fight._physics_process(1.0/60)
            fight._process(1.0/60)
            assert(fight.fx.size() <= fight.MAX_FX)
            if id==17:
                seen = seen or not fight.cabinet.waves.is_empty()
            for f in fight.fx:
                if f.id == id and (id<19 or f.kind=="union"):
                    seen=true
            if i in [3,19,34,56]:
                await process_frame
        assert(seen)
    assert(assets.size()==26)
    hero.free()
    enemy.free()
    await process_frame
    print("EVOLUTION_PASS art=26 retired=7 unions=7")
    quit()
