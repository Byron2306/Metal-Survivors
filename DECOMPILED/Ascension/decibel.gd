extends Node2D
## Cosmetic only. The combat queue supplies each actual blast center and radius.
const ART = preload("res://Textures/Metal/decibel.png")
const LIFE := 0.57
var waves := []
var kick := 0.0
var electric := false

func _ready():
    name = "LastDecibel"
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func pulse(at: Vector2, reach: float, voltage: bool):
    electric = voltage
    kick = 1.0
    if waves.size() >= 3:
        waves.pop_front()
    waves.append({"at":at, "radius":reach, "age":0.0})

func _process(delta: float):
    kick = maxf(0.0, kick - delta * 3.8)
    for wave in waves:
        wave.age += delta
    while not waves.is_empty() and waves[0].age >= LIFE:
        waves.pop_front()
    queue_redraw()

func _draw():
    var fight = get_parent()
    var tint := Color("56eaff") if electric else Color("ff931e")
    for wave in waves:
        var t: float = wave.age / LIFE
        var r: float = lerpf(12.0,wave.radius,1.0-pow(1.0-t,3))
        var alpha := 1.0 - t*t
        var pos: Vector2 = wave.at
        draw_arc(pos,r,0,TAU,96,Color(tint,0.21*alpha),9.0,true)
        draw_arc(pos,r,0,TAU,96,Color(tint,alpha),3.4,true)
        draw_arc(pos,r-3,0,TAU,96,Color(Color.WHITE,alpha),1.2,true)
        # An equalizer around the wavefront, growing inward from the hit radius.
        for i in 40:
            var a := TAU * i / 40.0 + t*0.17
            var dir := Vector2.from_angle(a)
            var h := 4.0 + 0.055*r*(1.0+sin(i*4.7+t*16.0))
            draw_line(pos+dir*(r-h),pos+dir*r,Color(tint,alpha),2.4,true)
    # Hover above the player without covering the musician or moving the hit zone.
    var anchor: Vector2 = fight.hero.global_position + Vector2(0,-66+sin(fight.clock*3.0)*2.0-kick*10.0)
    var size := Vector2.ONE * (52.0 + 25.0*kick)
    for side in [-1.0,1.0]:
        var x := anchor + Vector2(side*size.x*0.47,0)
        for bar in 5:
            var u := x + Vector2(side*bar*3.5,0)
            var h := Vector2(0,(5-bar)*(1.2+kick*2.4)*(0.7+0.3*sin(fight.clock*15+bar)))
            draw_line(u-h,u+h,Color(tint,0.72+0.28*kick),2.2,true)
    draw_texture_rect(ART,Rect2(anchor-size/2,size),false,Color(1.0+kick*0.5,1.0+kick*0.3,1.0))
