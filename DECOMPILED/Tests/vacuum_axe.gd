extends SceneTree
const Gem = preload("res://Objects/experience_gem.tscn")
const Axe = preload("res://Player/Attack/rune_axe.tscn")
const Magnet = preload("res://Objects/pickup_magnet.tscn")
class Hero extends Node2D:
    var pickup_radius_bonus := 20.0
    var spell_size := 0.5
    var damage_multiplier := 1.0
    var projectile_speed_multiplier := 1.0

var xp := 0
func _initialize():
    call_deferred("run")

func run():
    var arena := Node2D.new()
    root.add_child(arena)
    var hero := Hero.new()
    arena.add_child(hero)
    hero.add_to_group("player")
    var collector := Area2D.new()
    collector.collision_mask = 8
    collector.collision_layer = 0
    var hit := CollisionShape2D.new()
    hit.shape = CircleShape2D.new()
    hit.shape.radius = 12
    collector.add_child(hit)
    hero.add_child(collector)
    collector.area_entered.connect(func(item):
        if item.has_method("vacuum_to"):
            xp += item.collect()
            assert(item.collect() == 0)
    )
    var unrelated := Area2D.new()
    unrelated.add_to_group("loot")
    arena.add_child(unrelated)
    for i in 120:
        var gem = Gem.instantiate()
        gem.position = Vector2(100 + i * 250, -i * 40)
        gem.experience = [1,5,25][i%3]
        arena.add_child(gem)
    var drop = Magnet.instantiate()
    drop.position = Vector2(-600,100)
    arena.add_child(drop)
    drop.collect()
    assert(get_nodes_in_group("xp_gems").size() == 120)
    for gem in get_nodes_in_group("xp_gems"):
        assert(gem.target == hero)
    var later = Gem.instantiate()
    later.position = Vector2(-8000,300)
    arena.add_child(later)
    var axe = Axe.instantiate()
    hero.add_child(axe)
    axe.start_swing(1)
    var fx = axe.get_child(-1)
    var original: Vector2 = axe.sprite.get_rect().size * axe.sprite.scale.abs()
    assert(fx.width >= maxf(64.0, maxf(original.x, original.y)))
    assert(axe.scale.is_equal_approx(Vector2.ONE * 1.5))
    assert(fx.circle == axe.col_shape and axe.damage == 3)
    print("Rune Axe original ", original, " new ", fx.width, " upgraded ", fx.width * axe.scale.x)
    for frame in 150:
        await physics_frame
        hero.position.y += 2
        if frame == 5:
            assert(fx.history.size() > 0)
    assert(xp == 1240 and later.target == null and hero.pickup_radius_bonus == 20.0)
    assert(get_nodes_in_group("xp_gems").size() == 1)
    arena.queue_free()
    await process_frame
    await process_frame
    print("PASS vacuum_axe 120 gems 1240 XP")
    quit()
