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
    assert(anim.sprite_frames.get_animation_speed("banger") == 12.0)
    for i in 6:
        var frame = anim.sprite_frames.get_frame_texture("banger",i)
        assert(frame.atlas.resource_path == "res://Textures/Metal/Base/headbang.png")
        assert(frame.atlas.get_size()==Vector2(510,85) and frame.region==Rect2(85*i,0,85,85))
    var changed := {}
    for i in 10:
        changed[anim.frame] = true
        await create_timer(0.065).timeout
    assert(changed.size() >= 4)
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
    for rune in ["fehu","mannaz","othala"]:
        var zone = load("res://Player/Attack/galdr_zone.tscn").instantiate()
        zone.rune_name = rune
        root.add_child(zone)
        var fx = zone.get_child(-1)
        assert(fx.icon.resource_path.ends_with("/"+rune+".png"))
        zone.free()
    print("HEADBANG_PASS frames=",changed.size()," galdr=3")
    print("ENCORE_PASS picks=4 banger=6 blast=13 parts=5")
    quit()
