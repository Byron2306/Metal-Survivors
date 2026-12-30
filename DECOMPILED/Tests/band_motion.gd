extends SceneTree

const Band = preload("res://Player/performer.gd")

func _initialize():
    check.call_deferred()
    create_timer(8.0,true).timeout.connect(func(): quit(1))

func check():
    var roster = root.get_node("Global").valid_characters
    assert(roster.size() == 12)
    var used := {}
    for path in roster:
        var motion := Band.new()
        var sprite := Sprite2D.new()
        root.add_child(sprite)
        motion.setup(sprite,path)
        used[sprite.texture.resource_path] = true
        assert(sprite.frame == 0 and sprite.hframes == 5)
        var sheet := sprite.texture.get_image()
        assert(sheet.get_size()==Vector2i(1440,272))
        var poses := {}
        for i in 5:
            var pose := sheet.get_region(Rect2i(i*288,0,288,272))
            var rect := pose.get_used_rect()
            assert(rect.size.y >= 192 and rect.end.y == 272 and rect.size.x > 72 and rect.position.x > 0 and rect.end.x < 288)
            poses[hash(pose.get_data())] = true
        assert(poses.size()==5)
        var played := {}
        for i in 36:
            motion.advance(Vector2.LEFT,1.0/60)
            assert(sprite.flip_h and sprite.frame>0)
            played[sprite.frame]=true
        assert(played.size()==4)
        motion.advance(Vector2.UP,0.01)
        assert(sprite.flip_h)
        motion.advance(Vector2.RIGHT,0.01)
        assert(not sprite.flip_h)
        motion.advance(Vector2.ZERO,0.8)
        assert(sprite.frame==0 and sprite.get_rect().end.y==0)
        motion.advance(Vector2.RIGHT,0.1,true)
        assert(sprite.frame==0 and sprite.scale==Band.ART_SCALE)
        assert(sprite.get_rect().size * sprite.scale == Vector2(72,68))
        for fps in [30, 60, 144]:
            for speed in [60, 140, 200, 500]:
                motion.advance(Vector2.ZERO, 0.1)
                var changes := 0
                var previous := 1
                for tick in range(4 * fps):
                    motion.advance(Vector2.RIGHT * float(speed) / fps, 1.0 / fps)
                    if sprite.frame != previous:
                        assert(sprite.frame == previous % 4 + 1)
                        changes += 1
                        previous = sprite.frame
                assert(changes >= 25 and changes <= 34)
                if speed >= 140:
                    assert(changes >= 33)
        sprite.free()
    assert(used.size()==12)
    assert(load("res://Player/player.gd").can_instantiate())
    var hero = CharacterBody2D.new()
    root.add_child(hero)
    hero.set_script(load("res://Player/player.gd"))
    hero.sprite = Sprite2D.new()
    hero.add_child(hero.sprite)
    hero.performer.setup(hero.sprite, roster[0])
    hero.add_child(hero.ascensions)
    hero.ascensions.name = "Ascensions"
    hero.add_child(hero.cases)
    hero.set_physics_process(true)
    Input.action_press("right")
    for n in 5:
        await physics_frame
    assert(hero.position.x>0 and hero.sprite.frame>0)
    hero._confusion_active = true
    await physics_frame
    await physics_frame
    assert(hero.sprite.flip_h)
    Input.action_release("right")
    await physics_frame
    await physics_frame
    assert(hero.sprite.frame==0)
    hero.free()
    print("BAND_PASS roster=12 poses=60 idle run turn stop fear")
    quit()
