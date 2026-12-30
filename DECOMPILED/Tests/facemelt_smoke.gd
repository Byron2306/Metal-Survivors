extends SceneTree
class Target extends Node2D:
    var hp = 100
    var boss_resource_paths = []
    var hits = 0
    func kill_by_facemelt(_xp):
        hits += 1
    func _on_hurt_box_hurt(damage, _angle, _force, _weapon):
        hp -= damage
func _initialize():
    run.call_deferred()
func run():
    var player = Node2D.new()
    root.add_child(player)
    player.add_to_group("player")
    var enemy = Target.new()
    var boss = Target.new()
    var far = Target.new()
    far.position.x = 100000
    boss.boss_resource_paths = [""]
    for e in [enemy,boss,far]:
        root.add_child(e)
        e.add_to_group("enemy")
    var hud = load("res://Player/GUI/item_container.tscn").instantiate()
    root.add_child(hud)
    for id in ["rebellion1","facemelt1","facemelt2","facemelt3","facemelt4"]:
        hud.set_upgrade(id)
        assert(hud.texture_node.texture.resource_path == root.get_node("UpgradeDb").UPGRADES[id].icon)
    for kind in ["freeze","luck","magnet","facemelt"]:
        var pick = load("res://Objects/pickup_" + kind + ".tscn").instantiate()
        root.add_child(pick)
        assert(pick.sprite.texture.resource_path.ends_with("/"+kind+".png"))
        if kind == "facemelt":
            pick.collect()
            pick.collect()
            await process_frame
            await process_frame
            assert(enemy.hits == 1 and boss.hp == 100 and far.hits == 0)
            assert(player.get_child(0).get_node("Burst").size == root.get_visible_rect().size)
        else:
            pick.queue_free()
    for level in [2,3,4]:
        boss.hp = 100
        var weapon = load("res://Player/Attack/facemelt.tscn").instantiate()
        player.add_child(weapon)
        weapon.trigger(player,level)
        await process_frame
        await process_frame
        assert(boss.hp == [100,100,90,82,74][level])
    assert(enemy.hits == 4 and far.hits == 0)
    await create_timer(1.1).timeout
    assert(player.get_child_count() == 0)
    print("PASS HUD, pickups, wipe, boss scaling, cleanup")
    quit()
