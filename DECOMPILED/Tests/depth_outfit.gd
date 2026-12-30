extends "res://Tests/black_pit.gd"
const Depth=preload("res://World/chapel_depth.gd")
const Performer=preload("res://Player/performer.gd")

func dress_late(sprite,path,member,look):
    Performer.new().setup(sprite,path)
    Depth.Crew.dress(sprite,member,look)

func run():
    var stage=Node2D.new()
    stage.scene_file_path="res://World/level2.tscn"
    root.add_child(stage)
    var src=Sprite2D.new()
    src.centered=false
    src.scale=Vector2.ONE*1.2
    src.texture=ImageTexture.create_from_image(Image.load_from_file(OS.get_environment("PIT_IMAGE")))
    stage.add_child(src)
    var board=Floor.new()
    assert(board.prepare(src))
    stage.add_child(board)
    var n=0
    for path in root.get_node("Global").valid_characters:
        var member=Depth.Crew.P.key(path)
        for look in 4:
            var h=CharacterBody2D.new()
            h.name="Player"
            var sprite=Sprite2D.new()
            sprite.name="Sprite2D"
            h.add_child(sprite)
            h.position=Vector2(262,130)*src.scale
            stage.add_child(h)
            # The game schedules outfit setup during player ready. The stage
            # mounts the floor synchronously before the deferred call runs.
            dress_late.call_deferred(sprite,path,member,look)
            Depth.install(stage,board)
            var fx=stage.get_node("ChapelDepth")
            await frames(3)
            assert(fx.applied and sprite.material==fx.mat,"Lost depth after "+member+" outfit "+str(look))
            assert(fx.shadow==sprite.get_node("FootShadow"))
            assert(fx.shadow.modulate.a==0)
            if look>0:
                assert(fx.mat.get_shader_parameter("look")==float(look))
                assert(fx.mat.get_shader_parameter("ink")==Color(Depth.Crew.COLOR[Depth.Crew.P.BAND.find(member)]))
            key(KEY_F4)
            assert(not fx.applied and sprite.material==fx.previous and fx.shadow.modulate.a>0)
            key(KEY_F4)
            await frames(2)
            assert(fx.applied and sprite.material==fx.mat)
            h.position+=Vector2(0,240)
            fx._process(0)
            assert(fx.shadow.modulate.a>0)
            fx.free()
            h.free()
            n+=1
    stage.free()
    assert(n==48)
    print("DEPTH_OUTFIT_PASS 12 performers x 4 looks, deferred outfit, shadow and F4")
    quit()
