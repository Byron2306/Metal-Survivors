extends SceneTree
const Depth=preload("res://World/chapel_depth.gd")
const Floor=preload("res://World/tour_floor.gd")
const V=preload("res://World/venues.gd")
const ART=preload("res://Textures/Metal/Band/axel.png")
const SCALE=[0.55,1.2,1.47,0.685,1.44,0.6,0.8,1.0,0.8,1.0,0.8,0.8]
class Dummy extends Node2D:
    func _on_hurt_box_hurt(): pass

func _initialize():
    var path=OS.get_environment("METAL_TEST_PROFILE")
    if path.is_empty() or not OS.get_user_data_dir().begins_with(path+"/"): quit(2)
    else: run.call_deferred()

func actor(stage,is_enemy=true):
    var a=Dummy.new()
    if is_enemy: a.add_to_group("enemy")
    else: a.name="Player"
    var s=Sprite2D.new()
    s.name="Sprite2D"
    s.texture=ART
    s.hframes=5
    s.scale=Vector2.ONE*0.195
    a.add_child(s)
    stage.add_child(a)
    return a

func run():
    var paths=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("TOUR_IMAGES")))
    var graph=OS.get_environment("R11_RENDER")=="1"
    var bench=graph and DisplayServer.get_name()!="headless"
    if graph and not bench:
        quit(3)
        return
    var traces=0
    var worst=0
    var count=0
    for key in paths:
        var stage=Node2D.new()
        stage.scene_file_path="res://World/"+key+".tscn"
        root.add_child(stage)
        var floor_node=Floor.new()
        var src=Sprite2D.new()
        stage.add_child(src)
        src.centered=false
        src.position=Vector2(-458,-654)
        src.scale=Vector2.ONE*SCALE[count]
        src.texture=ImageTexture.create_from_image(Image.load_from_file(paths[key]))
        assert(floor_node.prepare(src))
        stage.add_child(floor_node)
        var h=actor(stage,false)
        var crowd=[actor(stage)]
        var custom=actor(stage)
        var kept=CanvasItemMaterial.new()
        custom.get_node("Sprite2D").material=kept
        Depth.install(stage,floor_node)
        var fx=stage.get_node("ChapelDepth")
        assert(fx.applied and fx.mat and fx.crowd and fx.local_pixels.get_size()==Vector2i(768,512))
        var polys=Depth.ROOFS if key=="level2" else Depth.Atlas.ROOFS[key]
        traces+=polys.size()
        worst=maxi(worst,fx.setup_us)
        var anchor=Vector2.ZERO
        for poly in polys:
            assert(poly.size()%2==0 and poly.size()>=6)
            var mean=Vector2.ZERO
            for k in range(0,poly.size(),2):
                assert(poly[k]>=0 and poly[k]<=768 and poly[k+1]>=0 and poly[k+1]<=512)
                mean+=Vector2(poly[k],poly[k+1])
            mean*=2.0/poly.size()
            if anchor==Vector2.ZERO and fx.local_pixels.get_pixelv(Vector2i(mean)).r>0:
                anchor=mean
        assert(anchor!=Vector2.ZERO)
        var marks=OS.get_environment("R11_MASKS")
        if not marks.is_empty(): fx.local_pixels.save_png(marks+"/"+key+".png")
        var center=src.position+anchor*2*src.scale
        root.canvas_transform=Transform2D(0,root.get_visible_rect().size*0.5-center)
        h.position=center
        for i in 95: crowd.append(actor(stage))
        var gone=actor(stage)
        gone.free()
        await process_frame
        await process_frame
        assert(custom.get_node("Sprite2D").material==kept)
        custom.free()
        for e in crowd:
            var s=e.get_node("Sprite2D")
            assert(s.material==fx.crowd)
            s.modulate=Color(0.8,0.45,1.0,0.68)
        fx.enabled=false
        fx._process(0.0)
        for e in crowd:
            var s=e.get_node("Sprite2D")
            assert(s.material==null and s.modulate.is_equal_approx(Color(0.8,0.45,1.0,0.68)))
            s.modulate=Color.WHITE
        fx.enabled=true
        fx._process(0.0)
        assert(crowd[-1].get_node("Sprite2D").material==fx.crowd)
        for offset in [-3,0,4]:
            h.position=center+floor_node.period*offset
            fx._process(0.0)
            assert(is_equal_approx(fx.mat.get_shader_parameter("anchor_y"),offset+anchor.y/512.0))
        h.position=center
        if bench: await measure(fx,crowd,center,key)
        else: cpu_probe(fx,crowd,h,center,key)
        fx.free()
        for e in crowd: assert(e.get_node("Sprite2D").material==null)
        stage.free()
        await process_frame
        count+=1
        print("STAGE_OK ",key," masks ",polys.size())
    assert(count==12)
    print("TOUR_DEPTH_PASS 12 stages, 96 actors per stage, ",traces," traces, worst setup us ",worst)
    quit()

func measure(fx,crowd,center,key):
    var results=[[],[]]
    var shots=[]
    for i in 64:
        var spark=Sprite2D.new()
        spark.texture=preload("res://Guitars/0.png")
        spark.scale=Vector2.ONE*16.0/spark.texture.get_width()
        fx.get_parent().add_child(spark)
        shots.append(spark)
    for mode in [0,1,1,0,0,1]:
        fx.enabled=mode==1
        fx._process(0)
        var times=[]
        var prev=Time.get_ticks_usec()
        for frame in 126:
            for i in crowd.size():
                crowd[i].position=center+Vector2((i%12-5.5)*43+sin(frame*0.054+i)*39,(floori(i/12.0)-3.5)*35+cos(frame*0.07+i)*23)
            for i in shots.size():
                shots[i].position=center+Vector2.from_angle(i*2.4+frame*0.04)*(56+i*1.7)
            await RenderingServer.frame_post_draw
            var now=Time.get_ticks_usec()
            if frame>=26: times.append((now-prev)/1000.0)
            prev=now
        times.sort()
        results[mode].append(times[94])
    for samples in results: samples.sort()
    var off=results[0][1]
    var on=results[1][1]
    print("FRAME_TEST ",key," p95 medians ms off=",off," on=",on," change=",snappedf((on/maxf(0.001,off)-1)*100,0.1),"%"," REVIEW" if on>off*1.10 else "")

# Isolate CPU transform updates and the depth controller. Does not measure GPU or AI.
func cpu_probe(fx,crowd,h,center,key):
    var samples=[[],[]]
    for mode in [0,1,1,0,0,1]:
        fx.enabled=mode==1
        fx._process(0)
        var start=Time.get_ticks_usec()
        for n in 240:
            h.position=center+Vector2(n%60,0)
            for i in 96:
                crowd[i].position=center+Vector2((i*13+n)%320-160,(i*17+n)%190-95)
            fx._process(0.016)
        samples[mode].append((Time.get_ticks_usec()-start)/240.0)
    for sample in samples: sample.sort()
    print("CPU_US ",key," ",samples[0][1]," ",samples[1][1])
