extends SceneTree

class Hero extends Node2D:
    var effect_duration_multiplier := 1.0
    var spell_size := 0.0
    var projectile_speed_multiplier := 1.0
    var damage_multiplier := 1.0

func _initialize():
    test.call_deferred()

func test():
    var hero := Hero.new()
    root.add_child(hero)
    hero.add_to_group("player")
    var colors := {}
    for n in 8:
        var pick = load("res://Player/Attack/razor_pick.tscn").instantiate()
        var native_scale = pick.get_node("Sprite2D").scale
        root.add_child(pick)
        pick.initialize(Vector2.RIGHT, n)
        assert(pick.sprite.texture == pick.textures[n % 4])
        assert(pick.sprite.scale == native_scale and pick.sprite.self_modulate.a == 1.0)
        colors[pick.sprite.texture.resource_path] = true
        pick.free()
    assert(colors.size() == 4)
    var dude = load("res://Player/Attack/bomb_banger.tscn").instantiate()
    dude.get_node("AudioStreamPlayer2D").stream = null
    root.add_child(dude)
    var anim = dude.animated_sprite
    assert(anim.animation == &"banger" and anim.is_playing() and anim.self_modulate.a == 1.0)
    assert(anim.sprite_frames.get_frame_count("banger") == 6)
    dude.audio_player.volume_db = -80
    dude.force_explode()
    assert(anim.animation == &"bomb" and anim.is_playing() and not dude.damage_timer.is_stopped())
    assert(anim.sprite_frames.get_frame_count("bomb") == 13)
    dude.free()
    var parts := {}
    for part in ["head","arm","foot","torso","hand"]:
        for rank in [1,4]:
            var body = load("res://Player/Attack/corpse_rain.tscn").instantiate()
            body.sprite_type = part
            body.level = rank
            body.get_node("AudioStreamPlayer").autoplay = false
            root.add_child(body)
            var fx = body.get_child(-1)
            fx._process(0.04)
            assert(fx.source == body.get_node(part.capitalize()+"Sprite"))
            assert(fx.source.visible and fx.source.self_modulate.a == 0.0)
            assert(is_equal_approx(fx.width,28.0 if rank == 1 else 36.4))
            parts[fx.icon.resource_path] = true
            body.free()
    assert(parts.size() == 5)
    print("ENCORE_PASS picks=4 banger=6 blast=13 parts=5")
    quit()
