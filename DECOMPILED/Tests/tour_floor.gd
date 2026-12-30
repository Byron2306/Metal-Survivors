extends SceneTree
const Floor=preload("res://World/tour_floor.gd")

func _initialize():
    run.call_deferred()

func run():
    var im=Image.create(193,129,false,Image.FORMAT_RGBA8)
    for y in 129:
        for x in 193: im.set_pixel(x,y,Color(float(x)/192,float(y)/128,0.8))
    var src=Sprite2D.new()
    src.texture=ImageTexture.create_from_image(im)
    src.centered=false
    src.position=Vector2(-458,-654)
    src.scale=Vector2(1.47,1.47)
    var result=Floor.polished(src.texture)
    assert(result.has_mipmaps() and result.get_pixel(98,77)==im.get_pixel(98,77))
    for y in 129: assert(result.get_pixel(0,y)==result.get_pixel(192,y))
    for x in 193: assert(result.get_pixel(x,0)==result.get_pixel(x,128))
    assert(im.get_pixel(0,0)!=im.get_pixel(192,128))
    var stage=Node2D.new()
    stage.scene_file_path="res://World/level3.tscn"
    var parallax=ParallaxBackground.new()
    parallax.name="ParallaxBackground"
    stage.add_child(parallax)
    var layer=ParallaxLayer.new()
    layer.name="ParallaxLayer"
    parallax.add_child(layer)
    src.name="Sprite2D"
    layer.add_child(src)
    var trigger=Node.new()
    trigger.ready.connect(func(): Floor.install(stage))
    stage.add_child(trigger)
    root.add_child(stage)
    Floor.install(stage)
    var board=stage.get_node("TourFloor")
    assert(board.visible and not src.visible)
    for z in [0.55,0.6,0.685,0.8,1.0,1.2,1.44,1.47]:
        board.scale=Vector2(z,z)
        board.period=board.scale*src.texture.get_size()
        board.select_mode(2)
        for j in range(-30,31):
            var view=Rect2(Vector2(1512.25*j,-903.65*j),Vector2(1650,820))
            board.fit_bounds(view)
            assert(Rect2(board.position,board.region_rect.size*board.scale).encloses(view))
            assert(board.position.is_equal_approx(src.position+board.last_cell*board.period))
    board.select_mode(0)
    assert(src.visible and not board.visible)
    board.select_mode(1)
    assert(board.texture==src.texture and not src.visible)
    stage.free()
    print("FLOOR_PASS 488 bounds, signed coordinates, untouched center, both seams, four corners, F8 modes")
    quit()
