extends Node2D
var age=0.0
var hit=false
@onready var hero=get_tree().get_first_node_in_group("player")

func _ready():
    z_index=3
    var audio=AudioStreamPlayer2D.new()
    audio.stream=preload("res://Audio/SoundEffect/slimeball.wav")
    audio.volume_db=-17
    if AudioServer.get_bus_index("SFX")>=0: audio.bus="SFX"
    add_child(audio)
    audio.play()

func _physics_process(dt):
    age+=dt
    if age>=1.45:
        queue_free()
        return
    if not hit and age<1.15 and is_instance_valid(hero) and hero.global_position.distance_squared_to(global_position)<=400:
        hit=true
        hero._on_hurt_box_hurt(9,global_position.direction_to(hero.global_position),0)
    modulate.a=clampf((1.45-age)/0.30,0,1)
    queue_redraw()

func _draw():
    for j in 3:
        var edge=PackedVector2Array()
        for i in 28:
            var a=i*TAU/28.0
            edge.append(Vector2.from_angle(a)*(21-4*j+sin(7*a+5*age)+cos(11*a+age)))
        draw_colored_polygon(edge,[Color("233000"),Color("80c207"),Color("d0ff41")][j])
    for i in 9:
        var t=fmod(age*1.6+i*0.37,1.0)
        var p=Vector2.from_angle(i*2.4)*14+Vector2.UP*(1-t)*t*62
        draw_circle(p,3*(1-t),Color("538404"))
        draw_circle(p-Vector2.ONE,1.7*(1-t),Color("efffa2"))
