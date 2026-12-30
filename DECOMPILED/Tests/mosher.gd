extends SceneTree

class Hero extends Node2D:
    var damage_multiplier := 1.0
    var projectile_speed_multiplier := 1.0
    var effect_duration_multiplier := 1.0

class Target extends Node2D:
    var hits := 0
    func _on_hurt_box_hurt(amount, dir, force):
        assert(dir == Vector2.RIGHT and force == 50)
        hits += amount

func _initialize():
    create_timer(8.0).timeout.connect(func(): quit(1))
    check.call_deferred()

func check():
    var view := SubViewport.new()
    view.size = Vector2i(800,600)
    root.add_child(view)
    view.canvas_transform = Transform2D(0,Vector2(2,2),0,Vector2(-200,-100))
    var hero := Hero.new()
    view.add_child(hero)
    hero.add_to_group("player")
    var foe := Target.new()
    view.add_child(foe)
    foe.add_to_group("enemy")
    for rank in range(1,5):
        var p = load("res://Player/Attack/mosh_projectile.tscn").instantiate()
        p.level = rank
        p.position = Vector2(250,200)
        p.direction = Vector2.RIGHT
        # Exercise play() on every corner without starting overlapping MP3 decoders.
        var sound: AudioStreamPlayer = p.get_node("snd_bounce")
        assert(sound.stream != null)
        sound.autoplay = false
        var sample := AudioStreamWAV.new()
        sample.format = AudioStreamWAV.FORMAT_16_BITS
        sample.mix_rate = 8000
        sample.data = PackedByteArray([0, 0, 0, 0])
        sound.stream = sample
        view.add_child(p)
        p.set_physics_process(false)
        assert(p.sprite.hframes == 6 and p.sprite.self_modulate.a == 1)
        assert(p.sprite.texture.get_size() == Vector2(720,120))
        assert(p.max_bounces == (2 if rank == 1 else 3))
        for i in 5:
            assert(p.sprite.frame == i)
            p._physics_process(0.1)
        foe.position = p.position + Vector2(15,0)
        foe.hits = 0
        p._on_body_entered(hero)
        assert(p.direction == Vector2.RIGHT)
        p.body_entered.emit(foe)
        assert(foe.hits == rank + 1 and p.direction == Vector2.LEFT)
        assert(p.sprite.frame == 5 and p.bounces == 0)
        p._physics_process(0.15)
        assert(p.sprite.flip_h)
        for i in p.max_bounces:
            p.position = Vector2(473,323)
            p.direction = Vector2.ONE.normalized()
            p._physics_process(0.02)
            assert(p.direction.x < 0 and p.direction.y < 0)
            assert(is_equal_approx(p.position.x,500.0 - p.shape_radius))
            assert(p.bounces == i+1)
            assert(p.is_queued_for_deletion() == (p.bounces == p.max_bounces))
        sound.stop()
        sound.stream = null
    # Flush the projectiles' queue_free calls before releasing their viewport.
    await process_frame
    await process_frame
    assert(view.get_child_count() == 2)
    view.queue_free()
    await process_frame
    await create_timer(0.75).timeout
    print("MOSH_PASS ranks=4 frames=6 impacts zoom corners")
    quit()
