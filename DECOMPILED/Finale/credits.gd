extends Node2D
@onready var wallet=get_node("/root/Global")
const ART=preload("res://Finale/arena.webp")
const SILENCE=preload("res://Finale/silence.webp")
const P=preload("res://Career/progression.gd")
const SCORE=preload("res://Finale/requiem.ogg")
const GOLD=Color("ffca63")
const ICE=Color("61ffea")
var clock:=0.0
var secret:=false
var performer:=""
var leaving:=false
var pages:=[]

func _ready():
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    secret=wallet.credits_route=="secret"
    performer=P.key(wallet.selected_character).capitalize()
    pages=[
        ["THE LAST CHORD","The last string snaps.","For one long second, even the crowd is still."],
        ["THE LOST CHOIR","Someone on the lost tapes counts the band in.","Twelve voices step out of the hiss. A thirteenth joins them."] if secret else
        ["SIDE A   /   THE CROWD","A boot hits the floor. Another answers.","The Silence forgot that a heartbeat is a drum."],
        ["SIDE B   /   HOME","There are thirteen names on the rehearsal door.","Tonight, nobody has to play alone."] if secret else
        ["THE ENCORE","Back at the Garage, the phone rings.","It’s New York. They want you back for a second night."],
        ["METAL SURVIVORS","Created by Byron    /    Lead guitar   "+performer,"Finale score    •    The End of All Music"],
        ["WORLD TOUR    /    CREW","New York    •    Mexico City    •    Johannesburg    •    Tokyo","San Francisco    •    Tampa    •    Oslo    •    Cairo"],
        ["THANK YOU FOR PLAYING","Sydney    •    São Paulo    •    Mumbai    •    Reykjavík","One more song?"]
    ]
    var voice=preload("res://Career/legend_lines.gd").PLAYERS[maxi(0,P.BAND.find(P.key(wallet.selected_character)))]
    pages.insert(3,[performer.to_upper()+"    /    AFTER THE SHOW",voice[5],voice[7] if secret else voice[6]])
    var track=AudioStreamPlayer.new()
    track.stream=SCORE
    track.volume_db=-9
    add_child(track)
    track.play()

func _process(dt):
    clock+=dt
    queue_redraw()

func _unhandled_input(event):
    var tap=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
    if clock<0.45 or leaving: return
    if event.is_action_pressed("ui_cancel") or ((tap or event.is_action_pressed("ui_accept")) and clock>=4*(pages.size()-1)):
        leaving=true
        wallet.return_home()
    elif tap or event.is_action_pressed("ui_accept"):
        clock=(floor(clock/4)+1)*4

func line(t,y,px,color):
    draw_string(ThemeDB.fallback_font,Vector2(0,y),t,HORIZONTAL_ALIGNMENT_CENTER,640,px,color)

func _draw():
    var ink=ICE if secret else GOLD
    draw_texture_rect(ART,Rect2(0,0,640,360),false,Color(0.38,0.38,0.45))
    draw_texture_rect(SILENCE,Rect2(228,0,184,184),false,Color(1,1,1,maxf(0,1-clock/4)))
    if clock<2.2:
        for j in 72:
            var ray=Vector2.from_angle(TAU*j/72)
            var dist=clock*(40+((j*41)%114))
            var origin=Vector2(320,98)+ray*dist
            draw_line(origin,origin+ray*(5+j%13),Color(ink,1-clock/2.2),1.6,true)
    for i in 12:
        var a=i*TAU/12+clock*0.26
        var point=Vector2(320,100)+Vector2.from_angle(a)*minf(68,17*clock)
        draw_arc(point,11,0,TAU,24,ink,1.4,true)
        draw_circle(point,3,ink)
    draw_rect(Rect2(40,183,560,112),Color("0b0714ed"))
    var idx=mini(pages.size()-1,int(clock/4))
    var alpha=clampf(fmod(clock,4)*3,0,1) if clock<4*pages.size() else 1.0
    line(pages[idx][0],218,20,Color(ink,alpha))
    line(pages[idx][1],249,14,Color(Color.WHITE,alpha))
    line(pages[idx][2],272,13,Color(Color.WHITE,alpha))
    line("NEXT   /   A or click       •       GARAGE   /   Back" if idx<pages.size()-1 else "RETURN TO GARAGE    /    A or click",328,12,ink)
