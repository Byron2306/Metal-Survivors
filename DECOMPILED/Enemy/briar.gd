extends Node2D
var drop=false
var clock=0.0

func _process(dt):
    clock+=dt
    queue_redraw()

func _draw():
    var length=36 if drop else 129
    var windup=drop and get_parent()._windup_left>0.0
    if windup:
        var h=get_parent().global_position.distance_to(get_parent().get_meta("aim"))
        for side in [-1,1]:
            for i in 4:
                var tip=Vector2(h+side*(12+7*i),0)
                draw_polyline(PackedVector2Array([tip+Vector2(side*7,-9),tip,tip+Vector2(side*7,9)]),Color("f7de65",0.88-i*0.18),2,true)
    for k in [-1,1]:
        var vine=PackedVector2Array()
        for i in 29:
            var u=i/28.0
            var p=Vector2(lerpf(-length,length,u),k*(5+6*sin(u*14+clock*9)))
            if drop: p.y*=1.35
            vine.append(p)
        draw_polyline(vine,Color("201120"),9,true)
        draw_polyline(vine,Color("71942d"),5,true)
        draw_polyline(vine,Color("c1f454"),1.6,true)
        for j in range(2,28,6 if drop else 3):
            var p=vine[j]
            var tip=p+Vector2(7,k*(15 if drop else 12))
            draw_colored_polygon(PackedVector2Array([p-Vector2(6,0),tip,p+Vector2(4,0)]),Color("c23557"))
            draw_line(p+Vector2(3,0),tip,Color("fff2cb"),1.5,true)
