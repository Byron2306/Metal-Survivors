extends "res://Tests/black_pit.gd"
const Depth=preload("res://World/chapel_depth.gd")
func run():
    var stage=Node2D.new()
    stage.scene_file_path="res://World/level2.tscn"
    root.add_child(stage)
    var h=Node2D.new()
    h.name="Player"
    stage.add_child(h)
    var sprite=Sprite2D.new()
    sprite.name="Sprite2D"
    h.add_child(sprite)
    var src=Sprite2D.new()
    src.centered=false
    src.position=Vector2(-321,459)
    src.scale=Vector2.ONE*1.2
    src.texture=ImageTexture.create_from_image(Image.load_from_file(OS.get_environment("PIT_IMAGE")))
    stage.add_child(src)
    var floor_node=Floor.new()
    assert(floor_node.prepare(src))
    stage.add_child(floor_node)
    for look in 4:
        Depth.Crew.dress(sprite,"axel",look)
        var prior=sprite.material
        Depth.install(stage,floor_node)
        var fx=stage.get_node("ChapelDepth")
        assert(fx.mat==sprite.material and fx.mat!=prior)
        assert(Depth.pixels.get_pixel(131,73).r>0.18)
        assert(Depth.pixels.get_pixel(131,140).r==0)
        assert(Depth.pixels.get_pixel(113,24).r>0)
        for cell in [Vector2(-4,-3),Vector2.ZERO,Vector2(3,5)]:
            h.position=src.position+floor_node.period*cell+Vector2(262,130)*src.scale
            fx._process(0)
            assert(is_equal_approx(fx.mat.get_shader_parameter("anchor_y"),cell.y+130.0/1024))
        key(KEY_F4)
        fx._process(0)
        assert(not fx.mat.get_shader_parameter("live"))
        fx.free()
        assert(sprite.material==prior)
    stage.free()
    await frames()
    print("DEPTH_PASS steeple, road, repeats, skins, toggle and restore")
    quit()
