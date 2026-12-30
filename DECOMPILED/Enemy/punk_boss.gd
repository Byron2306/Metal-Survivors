extends "res://Enemy/enemy.gd"

# Sewer riot. The player can sidestep every burst, even at point blank.
const Spill = preload("res://Enemy/riot_spill.gd")
var _max_hp := 1.0
var _phase := 1
var wait := 1.4
var volley := 0
var warning := 0.0
var targets := PackedVector2Array()

func _ready():
    super._ready()
    _max_hp = maxf(1.0,hp)
    var speaker = AudioStreamPlayer.new()
    speaker.name = "Entrance"
    if AudioServer.get_bus_index("SFX")>=0: speaker.bus="SFX"
    speaker.volume_db=-5
    add_child(speaker)
    speaker.stream = _grate()
    speaker.play()

# Two steel impacts and a pressure release. No external audio import.
func _grate():
    var wav = AudioStreamWAV.new()
    wav.mix_rate=22050
    wav.format=AudioStreamWAV.FORMAT_16_BITS
    var buf=PackedByteArray()
    buf.resize(52920)
    var rng=RandomNumberGenerator.new()
    rng.seed=1482
    var prev=0.0
    for i in 26460:
        var t=float(i)/22050.0
        var s=t if t<0.24 else t-0.24
        var noise=rng.randf_range(-1,1)
        var hiss=(noise-prev)*0.22*exp(-3.0*absf(t-0.42))
        prev=noise
        var bang=exp(-8*s)*(0.39*sin(460*s+14*(1-exp(-35*s)))+0.21*sin(1874*s)+0.16*sin(2980*s)+noise*0.23)
        buf.encode_s16(2*i,int(clampf(bang+hiss,-1,1)*28500*minf(1,(1.2-t)*10)))
    wav.data=buf
    return wav

func _physics_process(dt):
    super._physics_process(dt)
    if not is_instance_valid(player) or hp<=0: return
    _phase=3 if hp<=_max_hp*0.33 else (2 if hp<=_max_hp*0.66 else 1)
    if warning>0:
        warning=maxf(0,warning-dt)
        if warning==0:
            for spot in targets:
                var pool=Spill.new()
                get_parent().add_child(pool)
                pool.global_position=spot
            targets.clear()
        queue_redraw()
        return
    wait-=dt
    if wait>0: return
    wait=3.1
    var center:Vector2=player.global_position
    var axis=global_position.direction_to(center)
    if axis.is_zero_approx(): axis=Vector2.RIGHT
    volley+=1
    targets.append(center)
    if _phase>=2:
        for side in [-1,1]:
            targets.append(center+axis.orthogonal()*side*60)
    if _phase==3:
        for side in [-1,1]:
            targets.append(center+axis*side*60)
    warning=0.95
    queue_redraw()

func _draw():
    for spot in targets:
        var c=to_local(spot)
        var r=20.0+warning*10.0
        var ink=Color("eaff39")
        draw_arc(c,r,0,TAU,28,Color("202004"),5,true)
        draw_arc(c,r,0,TAU,28,ink,2,true)
        draw_polyline(PackedVector2Array([c+Vector2(-10,11),c+Vector2(0,-14),c+Vector2(10,11)]),ink,3,true)
        draw_line(c+Vector2(-13,5),c+Vector2(12,-3),ink,3,true)
