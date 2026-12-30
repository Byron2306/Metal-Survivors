extends "res://Tests/garage.gd"
const Floor=preload("res://World/tour_floor.gd")
const Pit=preload("res://World/black_pit.gd")

func actor(mask):
    var who=CharacterBody2D.new()
    who.collision_layer=1 if mask==18 else 2
    who.collision_mask=mask
    var box=CollisionShape2D.new()
    box.shape=CapsuleShape2D.new()
    box.shape.radius=4
    box.shape.height=16
    box.position=Vector2(2,3)
    who.add_child(box)
    return who

func key(code):
    var e=InputEventKey.new()
    e.keycode=code
    e.pressed=true
    root.push_input(e,true)
    e.pressed=false
    root.push_input(e,true)

func run():
    var w=root.get_node("Global")
    var path=OS.get_environment("PIT_IMAGE")
    var tex
    if path.begins_with("res://"):
        tex=load(path)
    elif not path.is_empty():
        tex=ImageTexture.create_from_image(Image.load_from_file(path))
    else:
        tex=ImageTexture.create_from_image(Image.create(1536,1024,false,Image.FORMAT_RGBA8))
    assert(tex.get_size()==Pit.SIZE)
    var stage=Node2D.new()
    stage.scene_file_path="res://World/level2.tscn"
    var layer=ParallaxBackground.new()
    layer.name="ParallaxBackground"
    stage.add_child(layer)
    var strip=ParallaxLayer.new()
    strip.name="ParallaxLayer"
    layer.add_child(strip)
    var sprite=Sprite2D.new()
    sprite.name="Sprite2D"
    sprite.centered=false
    sprite.texture=tex
    sprite.scale=Vector2(1.2,1.2)
    strip.add_child(sprite)
    var h=actor(18)
    h.position=Vector2(423,319)
    h.name="Player"
    stage.add_child(h)
    var spawner=Node2D.new()
    spawner.name="EnemySpawner"
    stage.add_child(spawner)
    spawner.ready.connect(func(): Floor.pilot(stage))
    root.add_child(stage)
    var live=stage.get_node("BlackPit")
    assert(live.solid and not live.sandbox and live.detail==0)
    key(KEY_K)
    key(KEY_L)
    assert(live.solid and not paused)
    stage.remove_child(live)
    live.free()
    h.remove_meta("pit")
    stage.get_node("TourFloor").free()
    sprite.visible=true
    w.switch_profile("Sandbox")
    stage.scene_file_path="res://World/finale.tscn"
    Floor.pilot(stage)
    assert(not stage.has_node("BlackPit"))
    stage.scene_file_path="res://World/level2.tscn"
    Floor.pilot(stage)
    var board=stage.get_node("TourFloor")
    var pit=stage.get_node("BlackPit")
    await frames(4)
    assert(pit.solid and not pit.blocked(h.position,18))
    assert(not pit.blocked(Vector2(701,489)*1.2,48))
    assert(pit.shapes.size()==23 and pit.cells.size()>20)
    board.select_mode(0)
    assert(board.mode==1)
    var enemy=actor(16)
    enemy.add_to_group("enemy")
    spawner.add_child(enemy)
    enemy.position=Vector2(211,198)*1.2
    await frames(3)
    assert(pit.relocated==1 and not pit.blocked(enemy.global_position,16))
    var shot=actor(2)
    stage.add_child(shot)
    for tile in [Vector2i.ZERO,Vector2i(-1,-1),Vector2i(1,0)]:
        var offset=pit.base(tile)
        h.position=offset+Vector2(423,319)
        pit.update_pool(true)
        await physics_frame
        await physics_frame
        assert(pit.leased.has(tile))
        for target in [Vector2(253,192),Vector2(232,363),Vector2(650,311)]:
            var point=offset+target*1.2
            var start=point+Vector2.DOWN*126
            assert(pit.blocked(point))
            for body in [h,enemy]:
                body.position=start
                var hit=body.move_and_collide(Vector2.UP*126)
                assert(hit and hit.get_collider()==pit.leased[tile])
                body.position=offset+Vector2(423,319)
            shot.position=start
            assert(not shot.move_and_collide(Vector2.UP*126))
    h.position=Vector2(423,319)
    enemy.position=Vector2(810,630)
    pit.update_pool(true)
    await physics_frame
    key(KEY_J)
    assert(pit.detail==2)
    await frames(3)
    key(KEY_K)
    assert(not pit.solid)
    await physics_frame
    h.position=Vector2(232,420)*1.2
    assert(not h.move_and_collide(Vector2.UP*68))
    key(KEY_K)
    assert(not pit.solid)
    h.position=Vector2(423,319)
    key(KEY_K)
    assert(pit.solid)
    key(KEY_L)
    await frames()
    assert(paused and pit.editing)
    var at=pit.atlas().position+Vector2(230,363)*pit.atlas().size/Pit.SIZE
    var e=InputEventMouseButton.new()
    e.button_index=MOUSE_BUTTON_LEFT
    e.pressed=true
    e.position=at
    root.push_input(e,true)
    assert(pit.dragged==1)
    var motion=InputEventMouseMotion.new()
    motion.position=at+Vector2(16,0)
    root.push_input(motion,true)
    assert(pit.draft[1]!=pit.outlines[1])
    key(KEY_ENTER)
    assert(not paused and not pit.editing and pit.outlines[1]!=Pit.traced()[1])
    key(KEY_L)
    key(KEY_R)
    key(KEY_ESCAPE)
    assert(not paused and pit.outlines[1]!=Pit.traced()[1])
    stage.free()
    var new_stage=Node2D.new()
    new_stage.scene_file_path="res://World/level2.tscn"
    var bg=ParallaxBackground.new()
    bg.name="ParallaxBackground"
    new_stage.add_child(bg)
    var layer2=ParallaxLayer.new()
    layer2.name="ParallaxLayer"
    bg.add_child(layer2)
    var src=Sprite2D.new()
    src.texture=tex
    src.name="Sprite2D"
    src.centered=false
    src.scale=Vector2(1.2,1.2)
    layer2.add_child(src)
    var real=actor(18)
    real.name="Player"
    real.position=Vector2(423,319)
    new_stage.add_child(real)
    real.ready.connect(func(): Floor.pilot(new_stage))
    root.add_child(new_stage)
    await frames(2)
    assert(new_stage.get_node("BlackPit").solid)
    new_stage.free()
    print("PIT_PASS Black Metal, career and sandbox, 18 actor hits, 9 projectile crossings, tile repeats, spawn recovery, overlay, toggle, edit, cancel")
    quit()
