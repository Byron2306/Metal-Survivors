extends RefCounted
# Immediate-mode effects. Keep all random-looking variation out of gameplay RNG.
const INK=Color("130f38")

static func path(a:Vector2,b:Vector2,phase:int,small:=false) -> PackedVector2Array:
    var axis=b-a
    var span=axis.length()
    var side=axis.normalized().orthogonal()
    var n=7 if small else clampi(ceili(span/12.0),6,19)
    var bend=minf(6.0 if small else 13.0,span*0.18)
    var points=PackedVector2Array([a])
    for i in range(1,n):
        var t=float(i)/n
        var step=sin(phase*7.13+i*29.21+a.x*0.11+a.y*0.07)
        var offset=(0.55 if i%2 else -0.55)+step*0.64
        points.append(a+axis*(t+0.45*step/n)+side*bend*offset*sin(PI*t))
    points.append(b)
    return points

static func stroke(canvas,points:PackedVector2Array,c:Color,width:float,lean:bool):
    if not lean: canvas.draw_polyline(points,Color(c,c.a*0.23),width*2.5,true)
    canvas.draw_polyline(points,Color(INK,c.a*0.87),width+2.4,true)
    canvas.draw_polyline(points,c,width,true)
    canvas.draw_polyline(points,Color(Color.WHITE,c.a),width*0.41,true)

static func flare(canvas,p:Vector2,c:Color,r:float,angle:float):
    canvas.draw_circle(p,r*0.72,Color(c,0.28*c.a))
    var rays=PackedVector2Array()
    for j in 8:
        rays.append(p+Vector2.from_angle(angle+j*PI/4.0)*r*[1.0,0.18,0.76,0.18][j%4])
    canvas.draw_colored_polygon(rays,c)
    canvas.draw_circle(p,r*0.26,Color(Color.WHITE,c.a))

static func bolt(canvas,a:Vector2,b:Vector2,c:Color,clock:float,small:=false,lean:=false):
    var phase=floori(clock*18.0)
    if a.distance_squared_to(b)>4:
        var points=path(a,b,phase,small)
        var dir=a.direction_to(b)
        var scale=minf(a.distance_to(b)*0.38,32.0)
        if not lean:
            for k in 2:
                var start=points[int((points.size()-1)*(0.32+k*0.33))]
                var branch=dir.rotated((1 if k==0 else -1)*(0.71+0.35*sin(phase+k)))*scale
                var elbow=start+branch*0.37+dir*3
                var fork=PackedVector2Array([start,elbow,elbow-dir*4+branch*0.18,start+branch])
                canvas.draw_polyline(fork,Color(INK,c.a*0.82),3.8,true)
                canvas.draw_polyline(fork,c,2.3,true)
                canvas.draw_polyline(fork,Color(Color.WHITE,c.a*0.92),0.9,true)
        stroke(canvas,points,c,4.2 if small else 5.6,lean)
    flare(canvas,b,c,(7 if small else 14)*(1.0+0.16*sin(clock*32)),clock*4)

static func ring(canvas,p:Vector2,c:Color,reach:float,u:float,id:int,lean:bool):
    var pull=id in [3,19,21]
    var ice=id in [1,9,11]
    var r=maxf(2.0,reach*(1.0-u*u if pull else 1.0-pow(1.0-u,3)))
    var spin=u*(-1.5 if pull else 0.8)
    if not lean:
        canvas.draw_circle(p,r,Color(c,0.13*c.a))
        canvas.draw_arc(p,r,0,TAU,56,Color(c,0.32*c.a),13,true)
    canvas.draw_arc(p,r,0,TAU,56,Color(INK,0.86*c.a),6.5,true)
    canvas.draw_arc(p,r,0,TAU,56,c,4.5,true)
    canvas.draw_arc(p,r,0,TAU,56,Color(Color.WHITE,0.92*c.a),1.5,true)
    if lean: return
    for j in 6:
        var angle=spin+j*TAU/6
        var d=Vector2.from_angle(angle)
        var q=p+d*r
        var side=d.orthogonal()
        canvas.draw_arc(p,maxf(1,r*0.82),angle,angle+0.72,10,c,2.3,true)
        if ice:
            canvas.draw_colored_polygon(PackedVector2Array([q+d*12,q+side*4,q-d*17,q-side*4]),c)
            canvas.draw_line(q-d*10,q+d*8,Color(Color.WHITE,c.a),1.6,true)
        elif pull:
            canvas.draw_line(q,q-d*13+side*11,c,3,true)
            canvas.draw_line(q,q-d*13-side*11,c,3,true)
        else:
            canvas.draw_line(q-d*6,q+d*(8+7*sin(j*17.3)),c,3,true)
            canvas.draw_circle(q+d*18,2,Color(Color.WHITE,c.a))
    if id in [20,23]:
        var star=PackedVector2Array()
        for i in 6: star.append(p+Vector2.from_angle(spin+PI/2+i*TAU*2/5)*r*0.75)
        canvas.draw_polyline(star,c,2.5,true)

static func link(canvas,a:Vector2,b:Vector2,c:Color,u:float,id:int,lean:bool):
    if id in [5,18,22]:
        bolt(canvas,a,b,c,u*0.43,false,lean)
        return
    var d=a.direction_to(b)
    var side=d.orthogonal()
    if a.distance_squared_to(b)>1:
        if id in [8,13]:
            for signum in [-1,1]:
                var q=b+side*signum*14
                var edge=PackedVector2Array([a,b.lerp(a,0.32)+side*signum*9,b,q+d*16])
                stroke(canvas,edge,c,4.2,lean)
        else:
            var swing=sin(u*PI)*14 if id in [4,26] else 0.0
            var middle=a.lerp(b,0.5)+side*swing
            stroke(canvas,PackedVector2Array([a,middle,b]),c,6.0,lean)
            if not lean:
                for j in 3:
                    var t=fposmod(u*1.7+j*0.333,1.0)
                    var p=a.lerp(b,t)+side*(1-absf(2*t-1))*swing
                    canvas.draw_line(p-side*6,p+side*6,c,2.4,true)
    flare(canvas,b,c,20-11*u,u*PI)
