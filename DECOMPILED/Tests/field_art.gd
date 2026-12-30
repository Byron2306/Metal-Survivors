extends SceneTree
const FX = preload("res://Utility/base_fx.gd")

func _initialize():
    create_timer(8.0, true).timeout.connect(func(): quit(1))
    verify.call_deferred()

func verify():
    for tex in FX.FIELDS.values():
        assert(tex.get_width() >= 192 and tex.get_height() == tex.get_width())
    assert(FX.BONES.get_width() == 256 and FX.REBEL.get_width() == 384)
    var aura = load("res://Player/Attack/pentagram.tscn").instantiate()
    root.add_child(aura)
    var field = aura.get_child(-1)
    # The optional glow can be added after the combat art.
    for child in aura.get_children():
        if child.get_script() == FX:
            field = child
    assert(field.icon == FX.FIELDS.pentagram)
    assert(field.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)
    assert(aura.sprite.self_modulate.a == 0.0)
    for i in 4:
        aura.level = i + 1
        aura.update_stats()
        assert(field.circle.shape.radius == 50 + 10 * i)
        assert(aura.damage == 2 + i)
        assert(is_equal_approx(aura.damage_timer.wait_time, [1.0,1.0,0.6,0.4][i]))
        await process_frame
    aura.free()
    for key in ["ice_spikes","galdr_zone","rebellion","bone_smash"]:
        var scene = load("res://Player/Attack/" + key + ".tscn").instantiate()
        FX.attach(scene,key)
        var fx = scene.get_child(-1)
        if key == "rebellion":
            var old = scene.get_node("Anarchy")
            var badge = old.get_child(-1)
            assert(badge.texture == FX.REBEL and badge.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)
            assert((badge.scale * badge.texture.get_size()).is_equal_approx(old.texture.get_size()))
        else:
            assert(fx.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)
            if key != "bone_smash":
                assert(fx.icon in FX.FIELDS.values())
        scene.free()
    print("FIELD_PASS pentagram=4 ice galdr rebellion bone")
    quit()
