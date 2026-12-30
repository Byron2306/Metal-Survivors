extends RefCounted
const Bolt = preload("res://Utility/voltage.gd")
const FILE = "res://Guitars/relics.webp"
# Primary and secondary art, indexed in vault order.
const FACE = [4,5,6,7,1,9,0,3,8,5,11,15,0,8,8,4,0,10,9,12,13,14,9,7,11,3,1,15,15]
const SPRAY = [4,5,6,8,1,9,8,3,4,8,4,9,7,8,5,11,9,6,5,8,6,7,4,1,8,0,1,8,9]
static var sheet: Texture2D
var blits := 0
var lean := false

func _init():
    if sheet!=null: return
    # Also support a playtest patched before the editor imports new images.
    if FileAccess.file_exists(FILE):
        var image=Image.load_from_file(FILE)
        if image!=null: sheet=ImageTexture.create_from_image(image)
    else:
        sheet=load(FILE)

func stamp(c,index:int,p:Vector2,size:float,angle:float=0.0,alpha:float=1.0,tint:Color=Color.WHITE,flip:bool=false):
    if alpha<=0.005 or size<=0: return
    var cell=sheet.get_size()/4.0
    var src=Rect2(Vector2(index%4,floori(index/4.0))*cell+Vector2.ONE,cell-Vector2.ONE*2)
    c.draw_set_transform(p,angle,Vector2(-1,1) if flip else Vector2.ONE)
    c.draw_texture_rect_region(sheet,Rect2(-Vector2.ONE*size*0.5,Vector2.ONE*size),src,Color(tint,alpha),false,true)
    c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    blits+=1

func flash(c,a:Vector2,b:Vector2,t:float,hue:Color):
    if a.distance_squared_to(b)<4: return
    var trace=Bolt.path(a,b,int(t*21),lean)
    if lean:
        c.draw_polyline(trace,hue,2.4,true)
    else:
        Bolt.stroke(c,trace,hue,3,false)

func strike(c,s,u:float,hue:Color):
    var axis:Vector2=s.end-s.pos
    var bolt:bool=s.id in [5,18,22]
    var blade:bool=s.id in [8,13,14]
    var progress=minf(1,sqrt(u)*1.55)
    var at:Vector2=s.pos+axis*progress
    var flip=axis.x<0
    var tilt=axis.angle() if not flip else (-axis).angle()
    if bolt:
        flash(c,s.pos,s.end,s.age,hue)
        at=s.end
        tilt=u*2
    elif blade:
        tilt+=u*2.7-1.4
        if not lean and s.id==13: stamp(c,8,s.end,75,-tilt,hue.a,hue,true)
    if not lean and not bolt:
        for j in [2,1]:
            stamp(c,FACE[s.id],at-axis.normalized()*j*13,36-j*4,tilt,hue.a*(0.6-0.18*j),hue,flip)
    stamp(c,FACE[s.id],at,(65 if blade else 46)+sin(u*PI)*12,tilt,hue.a,Color.WHITE.lerp(hue,0.35),flip)

func wave(c,s,u:float,hue:Color):
    var id:int=s.id
    var inward:bool=id in [3,19,20,21]
    var f=1.0-pow(1.0-u,3)
    var radius:float=s.r*(1.0-u if inward else f)
    var n=1 if lean else (6 if s.r>70 else 3)
    for j in n:
        var a=id*1.31+TAU*j/n+u*(1.5 if inward else 0.56)
        var spin=a+u*2 if SPRAY[id] in [7,8,9] else sin(a)*0.45
        stamp(c,SPRAY[id],s.pos+Vector2.from_angle(a)*radius,clampf(s.r*0.44,20,54)*(1-u*0.32),spin,hue.a*0.86,Color.WHITE.lerp(hue,0.38))
    var size=clampf(s.r*0.91,38,106)*(0.52+0.54*sin(PI*sqrt(u)))
    var angle=u*4 if id in [3,23] else sin(u*TAU)*0.15
    var lift=Vector2.UP*(22+u*22) if id in [2,6,7,11,12,16,19,20,24,25,27] else Vector2.ZERO
    stamp(c,FACE[id],s.pos+lift,size,angle,hue.a,Color.WHITE.lerp(hue,0.24))

func paint(r,c):
    blits=0
    var p:Vector2=r.hero.global_position
    var t:float=r.hero.ascensions.clock
    lean=r.sparks.size()>12 or ("shot_budget" in r.hero and r.hero.shot_budget.live.size()>=40)
    if r.tape_active:
        flash(c,p,r.tape,t,Color("c380ff99"))
        stamp(c,2,r.tape,45+sin(t*6)*4,sin(t*4)*0.16)
    for m in r.marks:
        var well:bool=m.id==3
        var progress=1-clampf(m.left/(1.25 if well else 0.6),0,1)
        var reach=104 if well else 52
        var n=3 if lean else 6
        for j in n:
            var a=t*3+j*TAU/n
            stamp(c,8 if well else 4,m.pos+Vector2.from_angle(a)*reach*(1-progress*0.75),24,a,0.85,Color(r.LIST[m.id][1]))
        stamp(c,7 if well else 4,m.pos,reach*(0.62+progress*0.64),-t*4 if well else 0,0.87)
    for s in r.sparks:
        var u=clampf(s.age/0.46,0,1)
        var hue=Color(Color(r.LIST[s.id][1]),1.0-smoothstep(0.32,1.0,u))
        if s.end==null: wave(c,s,u,hue)
        else: strike(c,s,u,hue)
    if r.grace>0: stamp(c,3,p+Vector2.UP*31,72+sin(t*8)*6,0,minf(0.88,r.grace*5))
    if 26 in r.equipped:
        for j in 3:
            var a:float=r.orbit+j*TAU/3
            var d=Vector2.from_angle(a)
            if not lean: stamp(c,1,p+Vector2.from_angle(a-0.23)*54,24,0,0.38,Color.WHITE,d.y>0)
            stamp(c,1,p+d*54,32,sin(a)*0.22,1,Color.WHITE,d.y>0)
    # Each visible rib plate corresponds to exactly one stored block.
    for j in r.shields:
        var a:float=t*2+j*TAU/r.shields+0.65
        var tint=Color("e1aaff") if 12 in r.equipped and 6 not in r.equipped else Color.WHITE
        stamp(c,0,p+Vector2.from_angle(a)*39,27+sin(t*6+j)*1.5,sin(a)*0.18,1,tint)
