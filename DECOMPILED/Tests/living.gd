extends "res://Tests/venues.gd"
const Living=preload("res://World/living.gd")

func run():
    var paths=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("TOUR_IMAGES")))
    assert(paths.size()==12)
    var total=0
    var peak=0
    var fx_samples=[]
    var styles=[]
    var n=0
    for idx in ORDER.size():
        var id=ORDER[idx]
        var stage=Node2D.new()
        stage.scene_file_path="res://World/"+id+".tscn"
        root.add_child(stage)
        var src=Sprite2D.new()
        var im=Image.load_from_file(paths[id])
        assert(im and im.get_size()==Vector2i(1536,1024))
        src.texture=ImageTexture.create_from_image(im)
        src.scale=Vector2.ONE*ZOOM[idx]
        if id=="level3": src.position=Vector2(-458,-654)
        stage.add_child(src)
        var board=Floor.new()
        assert(board.prepare(src))
        stage.add_child(board)
        Living.install(stage,board)
        Living.install(stage,board)
        var fx=stage.get_node("Living")
        assert(fx and not styles.has(fx.style))
        styles.append(fx.style)
        assert(fx.position==board.origin and fx.scale*Living.TILE==board.period)
        assert(fx.get_child_count()==1 and fx.z_index<0)
        total+=fx.anchors.size()
        var before=fx.clock
        await frames(3)
        assert(fx.clock>before)
        for quality in [1,2]:
            Living.mode=quality
            for i in 12:
                var cell=Vector2(i%4-2,i/4-1)
                var anchor=fx.anchors[(i*7)%fx.anchors.size()][0]
                var pos=board.origin+cell*board.period+anchor*fx.scale
                assert(fx.to_global(cell*Living.TILE+anchor).is_equal_approx(pos))
                root.canvas_transform=Transform2D(0,Vector2(320,180)-pos)
                fx.elapsed=1.0
                await process_frame
                await process_frame
                assert(fx.quality==quality-1 and fx.count<=Living.LIMIT[fx.quality])
                if fx.last_us>0:
                    assert(fx.count>0)
                    fx_samples.append(fx.last_us)
                    peak=maxi(peak,fx.count)
                n+=1
        root.canvas_transform=Transform2D.IDENTITY
        if idx==0:
            key(KEY_F9)
            await frames()
            assert(Living.mode==3 and not fx.visible and fx.count==0)
            key(KEY_F9)
            key(KEY_F10)
            await frames()
            assert(Living.mode==0 and fx.visible and fx.monitor)
            key(KEY_F10)
            fx.warmup=0.0
            for j in 40: fx.adapt(0.03)
            assert(fx.quality==1)
            for j in 35: fx.adapt(0.04)
            assert(fx.quality==2)
            for j in 650: fx.adapt(0.016)
            assert(fx.quality==0)
            paused=true
            var t=fx.clock
            await frames()
            assert(fx.clock==t)
            paused=false
            board.select_mode(0)
            await frames()
            assert(not fx.visible)
            board.select_mode(2)
            await frames()
            assert(fx.visible)
        Living.mode=0
        stage.free()
    if not fx_samples.is_empty():
        fx_samples.sort()
        print("CPU submission only, microseconds median ",fx_samples[fx_samples.size()/2]," p95 ",fx_samples[int(fx_samples.size()*0.95)]," peak primitives ",peak)
    print("LIVING_PASS ",styles.size()," styles ",total," anchors ",n," camera checks + quality, pause, controls")
    quit()
