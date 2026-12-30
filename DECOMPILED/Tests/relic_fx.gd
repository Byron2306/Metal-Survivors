extends "res://Tests/instruments.gd"

class Recorder:
    var ops=[]
    var pos:Vector2
    var angle:float
    var flip:float
    func draw_set_transform(p,a,s):
        pos=p
        angle=a
        flip=s.x
    func draw_texture_rect_region(sheet,rect,src,color,_transpose,_clip):
        assert(Rect2(Vector2.ZERO,sheet.get_size()).encloses(src))
        ops.append([pos.x,pos.y,angle,flip,rect.size.x,src.position.x,src.position.y,src.size.x,color.to_html()])
    func draw_polyline(points,color,width,_aa):
        var path=[]
        for p in points: path.append([p.x,p.y])
        ops.append([path,color.to_html(),width])

func run():
    var h=musician()
    var r=h.guitars
    var fx=r.relics
    var c=Recorder.new()
    var start=Vector2(89,70)
    assert(fx.sheet.get_width()==768 and fx.sheet.get_height()==768)
    for n in 4:
        r.shields=n
        fx.paint(r,c)
        assert(fx.blits==n)
    r.shields=0
    for id in 28:
        for end in [null,start+Vector2(96,121)]:
            r.sparks.clear()
            r.burst(id,start,85,end)
            c.ops.clear()
            fx.paint(r,c)
            assert(fx.blits>=1)
            var before=c.ops.duplicate()
            c.ops.clear()
            r.sparks[0].age=0.21
            fx.paint(r,c)
            assert(fx.blits>=1 and before!=c.ops)
    r.equipped=[26,6,25]
    r.shields=3
    assert(r.block() and r.sparks.back().id==25 and r.shields==3)
    r.tape_active=true
    r.tape=start
    r.marks=[{"id":0,"pos":start,"left":0.25},{"id":3,"pos":start,"left":0.75}]
    for id in 40: r.burst(id%28,start,90)
    fx.paint(r,c)
    assert(fx.lean and r.sparks.size()==32 and fx.blits<=80)
    r.queue_redraw()
    await frames()
    h.queue_free()
    await frames()
    print("RELIC_PASS 28 instruments, 56 animated paths, shield counts, stacked effects and load budget")
    quit()
