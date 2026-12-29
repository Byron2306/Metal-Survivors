extends Node2D
const Score=preload("res://World/living_score.gd")
const TILE=Vector2(768,512)
const MODES=["Auto","Full","Lite","Off"]
const LIMIT=[360,144,0]
static var mode=0
var quality=0
var clock=0.0
var elapsed=0.0
var bad=0.0
var good=0.0
var warmup=1.5
var style=""
var floor_node
var anchors=[]
var trails=[]
var haze:Texture2D
var count=0
var last_us=0
var samples=PackedFloat32Array()
var cursor=0
var monitor=false
var banner
var notice=0.0
var report=0.0
var last_quality=-1
var stats=""
var visible_floor=true

static func install(stage,board):
    var key=stage.scene_file_path.get_file().get_basename()
    if not Score.MAPS.has(key) or stage.has_node("Living"): return
    if not board.original.texture.get_size().is_equal_approx(TILE*2.0): return
    var fx=new()
    fx.name="Living"
    fx.floor_node=board
    fx.position=board.origin
    fx.scale=board.scale*2.0
    fx.z_index=-90
    fx.prepare(key)
    stage.add_child(fx)

func prepare(key):
    var spec=Score.MAPS[key]
    style=spec[0]
    for row in spec[1]:
        var tint=Color(row[1])
        if row[0] in ["belt","lava"]:
            var path=Curve2D.new()
            for k in range(3,row.size(),2): path.add_point(Vector2(row[k],row[k+1]))
            trails.append([path,tint,row[0]=="lava",path.get_baked_length()])
        else:
            for k in range(3,row.size(),2):
                var p=Vector2(row[k],row[k+1])
                anchors.append([p,row[0],tint,float(row[2]),fposmod(p.x*0.039+p.y*0.113,TAU)])
    var im=Image.create(64,64,false,Image.FORMAT_RGBA8)
    for y in 64:
        for x in 64:
            var a=maxf(0.0,1.0-Vector2(x-31.5,y-31.5).length()/31.5)
            im.set_pixel(x,y,Color(1,1,1,a*a*(1.4-0.4*a)))
    haze=ImageTexture.create_from_image(im)
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    samples.resize(120)
    quality=0 if mode<2 else mode-1

func _ready():
    var layer=CanvasLayer.new()
    layer.layer=90
    add_child(layer)
    banner=Label.new()
    banner.position=Vector2(10,76)
    banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
    banner.add_theme_font_size_override("font_size",12)
    banner.add_theme_constant_override("outline_size",5)
    banner.add_theme_color_override("font_outline_color",Color.BLACK)
    banner.modulate=Color("ffda8b")
    banner.hide()
    layer.add_child(banner)

func _unhandled_key_input(event):
    if not event.pressed or event.echo or get_tree().paused: return
    if event.keycode==KEY_F9:
        mode=(mode+1)%4
        quality=0 if mode<2 else mode-1
        good=0.0
        bad=0.0
        notice=2.4
        elapsed=1.0
    elif event.keycode==KEY_F10:
        monitor=not monitor
        notice=0.0
    else: return
    report=1.0
    get_viewport().set_input_as_handled()

func adapt(dt):
    if mode!=0:
        quality=0 if mode==1 else mode-1
        return
    if warmup>0:
        warmup-=dt
        return
    var span=minf(dt,0.08)
    bad=clampf(bad+(span if dt>0.021 else -span*0.75),0.0,2.0)
    good=maxf(0.0,good+(span if dt<0.0185 else -span*3))
    if quality<2 and bad>1.0:
        if quality==0 or dt>0.034:
            quality+=1
            good=0.0
            bad=0.0
    elif quality>0 and good>5.0:
        quality-=1
        good=0.0
        bad=0.0

func _process(dt):
    if not is_instance_valid(floor_node):
        queue_free()
        return
    if monitor:
        samples[cursor]=dt*1000.0
        cursor=(cursor+1)%120
    adapt(dt)
    clock+=dt
    elapsed+=dt
    report+=dt
    notice=maxf(0.0,notice-dt)
    banner.visible=monitor or notice>0
    if banner.visible and report>=0.5:
        report=0.0
        stats=MODES[mode]+(" / "+MODES[quality+1] if mode==0 else "")
        if monitor:
            var sorted=samples.duplicate()
            sorted.sort()
            stats+="   %d FPS   p95 %.1f ms   FX %.2f ms   %d primitives"%[Engine.get_frames_per_second(),sorted[113],last_us/1000.0,count]
        banner.text="F9  Scenery  "+stats
    var show_fx=quality<2 and floor_node.visible
    visible=show_fx
    if not show_fx:
        last_us=0
        count=0
        visible_floor=false
        return
    if not visible_floor or last_quality!=quality or elapsed>=1.0/(30 if quality==0 else 15):
        elapsed=fmod(elapsed,1.0/(30 if quality==0 else 15))
        last_quality=quality
        visible_floor=true
        queue_redraw()

func _draw():
    var start=Time.get_ticks_usec()
    paint(get_global_transform_with_canvas().affine_inverse()*get_viewport_rect())
    last_us=Time.get_ticks_usec()-start

func glow(p:Vector2,c:Color,r:float,a:float,aspect=1.0):
    var extent=Vector2(r,r*aspect)
    draw_texture_rect(haze,Rect2(p-extent,2*extent),false,Color(c,a))
    count+=1

func line(a:Vector2,b:Vector2,c:Color,w:float):
    draw_line(a,b,c,w,true)
    count+=1

func shape(points,c):
    draw_colored_polygon(PackedVector2Array(points),c)
    count+=1

func oval(p,r,h,c,w=0.8,phase=0.0,arc=TAU):
    var pts=PackedVector2Array()
    var n=20 if arc>4 else 9
    for i in n+1:
        pts.append(p+Vector2.from_angle(phase+arc*float(i)/n)*Vector2(r,r*h))
    draw_polyline(pts,c,w,true)
    count+=1

func star(p,c,r,a):
    glow(p,c,r*2.8,a)
    line(p-Vector2(r,0),p+Vector2(r,0),Color(c,a),0.85)
    line(p-Vector2(0,r*1.35),p+Vector2(0,r*1.35),Color(Color.WHITE,a),0.8)

func paint(view:Rect2):
    count=0
    if quality>=2: return
    var budget=LIMIT[quality]
    weather(view,quality==0)
    var area=view.grow(115)
    var low=(area.position/TILE).floor()
    var high=(area.end/TILE).floor()
    var detail=quality==0
    for y in range(int(low.y),int(high.y)+1):
        for x in range(int(low.x),int(high.x)+1):
            var offset=Vector2(x,y)*TILE
            for trail in trails:
                var path=trail[0]
                var size=trail[3]
                var speed=47 if trail[2] else 79
                var spacing=21 if detail else 42
                for i in range(0,int(size),spacing):
                    if count>budget-4: return
                    var d=fposmod(clock*speed+i+(7*sin(i*2.7) if trail[2] else 0.0),size)
                    var p=offset+path.sample_baked(d)
                    if not view.grow(14).has_point(p): continue
                    var a=sin(PI*d/size)
                    if trail[2]:
                        a*=0.64+0.36*sin(0.3*i+4*clock)
                        glow(p,trail[1],19,a*0.72)
                        glow(p,Color("ffe379"),5.4,a*0.86)
                    else:
                        glow(p,trail[1],13,a*0.8)
                        line(p,offset+path.sample_baked(maxf(0,d-6)),Color("fff4a2",a*0.92),1.4)
            for anchor in anchors:
                if count>budget-20: return
                var p=offset+anchor[0]
                if not view.grow(absf(anchor[3])+32).has_point(p): continue
                motif(anchor[1],p,anchor[2],anchor[3],anchor[4],detail)

func motif(kind,p:Vector2,c:Color,r:float,phase:float,full:bool):
    var t=clock
    var u=fposmod(t*0.75+phase,1.0)
    var pulse=0.5+0.5*sin(3*t+phase)
    var flick=0.68+0.16*sin(t*13+phase)+0.13*sin(27*t-phase)
    var white=Color("fffbd3")
    match kind:
        "fire":
            glow(p,c,r*2.55,flick*0.75)
            glow(p+Vector2(0,3),c,r*1.6,0.45,0.25)
            for k in (3 if full else 2):
                var f=phase+k*3.7
                var b=p+Vector2(sin(f)*r*0.13,r*0.17)
                var tip=b+Vector2(sin(t*7+f)*r*0.22,-r*(flick+0.26*sin(10*t+f)))
                var w=Vector2((0.25-k*0.057)*r,0)
                var belly=b.lerp(tip,0.32)+Vector2(sin(9*t+f)*r*0.11,0)
                var neck=b.lerp(tip,0.67)+Vector2(sin(9*t+f-1.9)*r*0.1,0)
                shape([b-w*0.74,belly-w,neck-w*0.41,tip,neck+w*0.41,belly+w,b+w*0.74,b+Vector2(0,r*0.1)],Color(c.lerp(white,k*0.39),0.7))
                if full: glow(belly,white,r*0.39,0.48,1.52)
            if full:
                for i in 3:
                    var a=fposmod(phase+t*(0.63+i*0.14)+i*0.4,1.0)
                    var q=p+Vector2(7*sin(a*6+i),-r*(0.45+a*1.9))
                    line(q,q+Vector2(0.8,2),Color(white,1-a),1.1)
        "lamp","eyes":
            var f=0.4+0.48*pulse if kind=="eyes" else flick*0.55
            glow(p,c,r,f)
            glow(p,white,r*0.32,f,0.5)
            if full and kind=="lamp": glow(p+Vector2(0,r*0.56),c,r*0.75,0.22,0.26)
        "sign":
            var radius=absf(r)
            var a=(0.24 if sin(t*2+phase)>0.92 and sin(30*t)<0 else 0.65)+pulse*0.2
            var d=Vector2(radius,-0.35*r)
            glow(p,c,1.6*radius,a*0.55,0.69)
            line(p-d+Vector2(0,8),p+d+Vector2(0,8),Color(c,a),1.0)
            if full: star(p+d*(2*u-1),white,3,sin(u*PI)*a)
        "steam","smoke","ghost":
            var dark=kind=="smoke"
            var n=5 if full else 3
            for i in n:
                var f=fposmod(phase+i/float(n)+t*(0.26 if dark else 0.41),1.0)
                var q=p+Vector2(f*(sin(5*f+t+phase)*r*0.54+(r if dark else 0.0)),-f*r*2.5)
                glow(q,c,r*(0.43+f),sin(f*PI)*(0.45 if full else 0.37),1.36)
            if kind=="ghost":
                var head=p+Vector2(8*sin(phase+t),-r*(1.2+0.3*sin(t*2+phase)))
                glow(head,c,r*0.46,0.48,1.35)
                glow(head,white,4,0.9)
        "pool","tank":
            glow(p,c,r*1.35,0.26+0.21*pulse,0.47 if kind=="pool" else 1.6)
            for i in (4 if full else 2):
                var f=fposmod(t*(0.41+i*0.08)+phase+i*0.28,1.0)
                var q=p+Vector2(sin(phase+i*7.7)*r*0.58,r*(0.7-1.55*f) if kind=="tank" else r*0.16*cos(i*2.3)-6*f)
                var size=1.3+2.6*f
                oval(q,size,0.9,Color(c,sin(PI*f)*0.9))
                if full: glow(q-Vector2(0.6,0.9),white,2.3,sin(PI*f))
                if f>0.78: oval(q,3+24*(f-0.78),0.4,Color(c,1-f))
        "rune","crystal","flies":
            glow(p,c,r*1.6,pulse*0.48)
            if kind=="crystal":
                star(p+Vector2(0,sin(t*3+phase)*3),c,5+pulse*5,pulse)
                oval(p+Vector2(0,r*0.7),r*(0.5+u),0.3,Color(c,0.72*(1-u)))
            for i in (4 if full else 2):
                var a=phase+i*2.3+t*(0.7+i*0.13)
                var q=p+r*Vector2(sin(a),cos(1.5*a)*0.77-0.5)
                glow(q,c,5,0.58+0.4*sin(a*3))
                if full: glow(q,white,1.9,0.9)
        "water","portal","speaker":
            var portal=kind=="portal"
            if portal: glow(p,c,r,0.48+0.16*pulse,0.5)
            for i in (3 if full else 2):
                var f=fposmod(t*(1.62 if kind=="speaker" else 0.52)+phase+i*0.33,1.0)
                var rad=r*(0.32+f)
                var alpha=sin(f*PI)*0.78
                oval(p,rad,0.9 if kind=="speaker" else 0.36,Color(c,alpha),1.0,t+i*PI,TAU if kind=="speaker" else 2.65)
            if portal: glow(p,c,r*0.27,pulse*0.71,2.7)
        "orbit","sigil":
            var sigil=kind=="sigil"
            var h=0.48 if sigil else 0.37
            var a=t*0.79+phase
            oval(p,r,h,Color(c,0.4+0.27*pulse),1.0,a,4.6)
            for i in (3 if full else 1):
                var v=a+i*TAU/3
                var q=p+Vector2.from_angle(v)*Vector2(r,r*h)
                oval(p,r,h,Color(c,0.81),1.7,v-0.52,0.52)
                glow(q,c,14,0.95)
                glow(q,white,4,1.0)
            if sigil:
                var radius=r*0.78
                var prev=p+Vector2(0,-radius*h)
                for j in range(1,6):
                    var next=p+Vector2.from_angle(-PI/2+j*TAU*0.4)*Vector2(radius,radius*h)
                    line(prev,next,Color(c,0.06+pulse*0.32),1.25)
                    prev=next
        "weld":
            var spark=fposmod(phase+t*0.45,1.0)
            if spark>0.45: return
            spark/=0.45
            glow(p,c,r*(1.3-spark),0.87*(1-spark))
            for i in (7 if full else 3):
                var d=Vector2.from_angle(phase+i*2.4)*r*(0.7+0.6*sin(i*5.1))
                var q=p+d*spark+Vector2(0,r*(spark*spark-0.55*spark))
                line(q,q-d*0.17,Color(c,1-spark),1.25)
        "show","beam":
            var d=Vector2.from_angle(PI/2+(0.57*sin(t*2.3+phase) if kind=="show" else 0.0))*r
            var w=d.orthogonal()*0.19
            shape([p,p+d-w,p+d+w],Color(c,0.14+0.12*pulse))
            glow(p+d,c,r*0.31,0.48,0.42)
            glow(p,c,14,0.7)
        "disco":
            star(p+Vector2.from_angle(t*2+phase)*r*0.53,c,4+5*pulse,0.95)
            for j in (7 if full else 3):
                var a=t*1.75+j*TAU/7+phase
                var q=p+Vector2.from_angle(a)*Vector2(39,19)
                glow(q,Color.from_hsv(fposmod(j*0.17+t*0.15,1.0),0.58,1),5,0.86,0.55)
        "road_dust":
            # Fade before wrapping. The furthest edge stays within the anchor cull margin.
            var f=fposmod(t*0.18+phase,1.0)
            var envelope=sin(PI*f)
            var drift=p+Vector2((f-0.5)*42,4*f-2)
            for i in (4 if full else 2):
                var gust=phase+i*2.4+t*1.6
                var q=drift+Vector2((i-1.5)*3,2*sin(gust)-f*3)
                var spread=r*(1.1+0.55*f+0.12*cos(gust))
                glow(q,c.lerp(white,0.12*i),spread,envelope*envelope*(0.27-0.035*i),0.22+0.07*sin(gust))

func weather(view:Rect2,full:bool):
    var t=clock
    var wind=style in ["snow","blizzard"]
    var rain=style=="rain"
    var density=52 if wind or rain else 24
    if not full: density=density/3
    var span=view.size+Vector2(64,64)
    var start=view.position-Vector2(32,32)
    for i in density:
        var phase=i*2.39996
        var k=0.45+0.54*fposmod(i*0.61803,1.0)
        var a=0.52+0.44*sin(phase+t*2.1)
        var p=Vector2(i*367.34+57*sin(phase),i*593.1+35*cos(phase))
        var vel=Vector2(16,-14)
        if wind: vel=Vector2(-94 if style=="blizzard" else -27,44)
        elif rain: vel=Vector2(-43,235)
        elif style=="dust": vel=Vector2(82,8)
        elif style=="leaves": vel=Vector2(20,13)
        elif style=="mist": vel=Vector2(-9,-3)
        elif style=="stars": vel=Vector2(4,-2)
        p+=vel*t*k+Vector2(sin(t*k+phase)*7,cos(t*k*2+phase)*3)
        p=start+(p-start).posmodv(span)
        if wind:
            var shift=Vector2(sin(phase+t)*2,0)
            glow(p+shift,Color("ecfaff"),3.3*k,k*0.92,1.28)
        elif rain:
            line(p,p+vel*k*0.07,Color(0.65,0.84,1.0,0.34*k),0.78)
            if full and i%7==0:
                var f=fposmod(t*1.8+phase,1)
                var q=Vector2(137*i+63,173*i+85)
                oval(start+(q-start).posmodv(span),2+f*5,0.34,Color(0.7,0.86,1.0,0.44*(1-f)))
        elif style=="leaves":
            var d=Vector2.from_angle(t*2+phase)*k*3.8
            var h=d.orthogonal()*(0.33+0.18*sin(t*4+phase))
            shape([p-d,p-h,p+d,p+h],Color("ffd455" if i%2 else "adf254",0.77))
        elif style=="dust" or style=="mist":
            if i%3==0: glow(p,Color("ffcc86" if style=="dust" else "b3c7ed"),75,a*0.2,0.23)
            else: glow(p,Color("ffda8c" if style=="dust" else "a5deed"),3,a*0.7)
        elif style=="stars" or style=="glitter" or style=="magic":
            var c=Color("9df4ff" if style=="stars" else "ffecac")
            if full and i%3==0: star(p,c,3*k,a*0.81)
            else: glow(p,c,k*5,a*0.9)
        else:
            var c=Color("d9ff39" if style=="acid" else "ff882e")
            glow(p,c,k*6,a)
            if full: line(p,p+Vector2(0.6,-k*3),Color(c.lerp(Color.WHITE,0.56),a),k*1.3)
