extends SceneTree
class Hero extends Node2D:
    var damage_multiplier := 1.0
    var projectile_speed_multiplier := 1.0
    var effect_duration_multiplier := 1.0
    var spell_size := 0.0
    var spell_cooldown := 0.0
    var additional_attacks := 0
    var _weapon_disabled := false
    var collected_upgrades := ["ampwave4","power_chord5","icespear4"]
    var collectedWeapons := Node.new()
    func retire_weapon(_base): pass
    func _base_name(key): return key.left(-1)
    func get_effective_crit_chance(): return 0.0

class Slot extends Control:
    var upgrade := "ampwave4"
    var texture_node := TextureRect.new()

class Target extends Node2D:
    var hp := 500
    var _is_charmed := false
    func _on_hurt_box_hurt(n,_dir,_push,_source):
        hp -= n

func _initialize():
    create_timer(8.0,true).timeout.connect(func(): quit(1))
    run.call_deferred()

func run():
    var hero := Hero.new()
    root.add_child(hero)
    hero.add_to_group("player")
    hero.add_child(hero.collectedWeapons)
    var slot := Slot.new()
    hero.collectedWeapons.add_child(slot)
    slot.add_child(slot.texture_node)
    var fight = preload("res://Ascension/combat.gd").new()
    hero.add_child(fight)
    fight.set_physics_process(false)
    var amp = preload("res://Player/Attack/amp_wave.tscn").instantiate()
    amp.get_node("AudioStreamPlayer2D").autoplay = false
    amp.level = 4
    root.add_child(amp)
    assert(amp.visible and not amp.damage_timer.is_stopped())
    assert(fight.ascend(17))
    assert(amp.is_queued_for_deletion() and not amp.visible and amp.damage_timer.is_stopped())
    assert(slot.texture_node.texture.atlas.resource_path.ends_with("decibel_icon.png"))
    var rig = fight.cabinet
    assert(rig.visible and rig.ART.get_width() == 256)
    var enemy := Target.new()
    root.add_child(enemy)
    enemy.add_to_group("enemy")
    enemy.position = Vector2(12,12)
    for n in 3:
        fight._physics_process(0.01 if n==0 else 0.231)
        assert(rig.waves.size() == n+1)
        assert(rig.waves[n].radius == 100+n*30)
        assert(enemy.hp == 500-40*(n+1))
    assert(fight.fx.is_empty())
    await process_frame
    await process_frame
    rig._process(0.6)
    assert(rig.waves.is_empty() and rig.visible)
    assert(fight.ascend(9) and fight.ascend(25))
    fight._physics_process(0.01)
    assert(rig.electric and fight.cabinet == rig)
    print("DECIBEL_PASS retired HUD waves=3 damage=120 voltage")
    quit()
