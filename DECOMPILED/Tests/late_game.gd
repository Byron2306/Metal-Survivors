extends SceneTree
const Budget = preload("res://Utility/shot_budget.gd")
class Hero extends Node2D:
    var shot_budget := Budget.new()
    var damage_multiplier := 1.0
    var movement_speed := 60.0
    var effect_duration_multiplier := 1.5
    var projectile_speed_multiplier := 1.0
    var spell_size := 0.0
    var tornado_level := 4
class Dummy extends Node2D:
    var hits := 0
    func _on_hurt_box_hurt(_amount, _angle, _push):
        hits += 1
class Wave extends Resource:
    var time_start := 0
    var time_end := 1200
    var enemy_num := 100
    var enemy_spawn_delay := 1.0
    var spawn_delay_counter := 10
    var enemy: PackedScene

class Spawner extends "res://Utility/enemy_spawner.gd":
    func _ready():
        set_physics_process(false)
    func _should_trigger_special_event(_mult: float) -> bool:
        return false
    func _assign_movement_pattern(_enemy: Node, _time: int) -> void:
        pass
    func apply_enemy_scaling(_enemy: Node, _time: int) -> void:
        pass
    func get_random_position():
        return Vector2.ZERO

func check_spawn_cap(stage):
    var spawner := Spawner.new()
    var tick := Timer.new()
    tick.name = "Timer"
    spawner.add_child(tick)
    stage.add_child(spawner)
    var sample := Node2D.new()
    sample.add_to_group("enemy",true)
    var wave := Wave.new()
    wave.enemy = PackedScene.new()
    assert(wave.enemy.pack(sample) == OK)
    sample.free()
    spawner.spawns.append(wave)
    spawner.time = 1168
    spawner._on_timer_timeout()
    assert(spawner.get_child_count() - 1 == spawner._normal_limit())
    assert(get_node_count_in_group("enemy") == spawner._normal_limit())
    spawner.free()

func _initialize():
    create_timer(12.0,true).timeout.connect(func(): quit(1))
    test.call_deferred()
func test():
    var stage := SubViewport.new()
    stage.size = Vector2i(640,360)
    root.add_child(stage)
    var hero := Hero.new()
    stage.add_child(hero)
    hero.add_to_group("player")
    var budget := hero.shot_budget
    check_spawn_cap(stage)
    var targets := []
    for i in 96:
        var d := Dummy.new()
        stage.add_child(d)
        d.add_to_group("enemy")
        d.position = Vector2(30+i%12*20,30+floori(i/12.0)*20)
        targets.append(d)
    var rain = load("res://Player/Attack/corpse_rain.tscn")
    for hit in [false,true]:
        var part = rain.instantiate()
        part.position = Vector2(305,300)
        stage.add_child(part)
        part.set_physics_process(false)
        assert(part.max_bounces == 3)
        if hit:
            part._on_body_entered(targets[0])
            assert(targets[0].hits == 1)
        var fell_again := false
        for frame in 270:
            part._physics_process(1.0/60)
            if part.bounce_count > 0 and part.velocity.y > 0:
                fell_again = true
            if part.is_queued_for_deletion():
                break
        assert(fell_again and part.is_queued_for_deletion())
        await process_frame
    assert(budget.live.is_empty())
    # An overloaded mixed volley including the spears spawned by other spears.
    for kind in ["corpse_rain","tornado","ice_spear","bass","treble","beer","mosh_projectile"]:
        var packed = load("res://Player/Attack/"+kind+".tscn")
        for n in 18:
            var shot = packed.instantiate()
            for child in shot.get_children():
                if child is AudioStreamPlayer or child is AudioStreamPlayer2D:
                    child.autoplay = false
            shot.position = Vector2(320,180)
            shot.level = 4
            stage.add_child(shot)
            assert(budget.live.size() <= Budget.LIMIT)
            assert(budget.counts.get(kind,0) <= Budget.RULES[kind][0])
    assert(budget.live.size() == 64 and budget.rejected > 0)
    var removed := []
    var rune = load("res://Player/Attack/galdr_zone.tscn").instantiate()
    rune.remove_from_array.connect(func(_node): removed.append(true))
    stage.add_child(rune)
    assert(removed.size() == 1 and rune.is_queued_for_deletion())
    await physics_frame
    await physics_frame
    assert(budget.live.size() == 64)
    var peak := budget.live.size()
    var clipped := budget.rejected
    budget.advance(13.0,stage)
    await process_frame
    assert(budget.live.is_empty() and budget.expired == peak)
    for kind in Budget.RULES:
        var node := Node2D.new()
        stage.add_child(node)
        assert(budget.track(node,kind))
        node.free()
        assert(budget.counts[kind] == 0)
    var stray = rain.instantiate()
    stage.add_child(stray)
    stray.position = Vector2(-900,10)
    budget.advance(0.15,stage)
    assert(stray.is_queued_for_deletion())
    stage.free()
    await create_timer(0.35).timeout
    print("LATE_PASS enemies=96 peak=",peak," rejected=",clipped," cleared=",peak," families=",Budget.RULES.size())
    quit()
