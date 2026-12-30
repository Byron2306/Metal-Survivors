extends "res://Symphony/hall.gd"
func _enter_tree():pass
func _exit_tree():Art.library.clear()
class Dancer:
    var body
    var cycle=0.0
    var prior=-1
    func advance(offset,dt,frozen=false):
        if not body: return
        if absf(offset.x)>0.01: body.flip_h=offset.x<0
        var n=0
        if offset.length()>0.01 and not frozen:
            cycle=fmod(cycle+minf(offset.length()/40.0,dt*2.0),1.0)
            n=[1,2,3,4,5,3][int(cycle*6)]
        if prior!=n:
            prior=n
            body.texture=preload("res://Symphony/art.gd").frame("lead",n)

func configure(actor):
    hero=actor
    hero.opening=[]
    hero.spell_size+=0.12
    hero.effect_duration_multiplier+=0.1
    hero.maxhp=maxi(1,int(hero.maxhp*0.95))
    hero.hp=mini(hero.hp,hero.maxhp)
    hero.sprite.hframes=1
    hero.sprite.vframes=1
    hero.sprite.frame=0
    hero.sprite.modulate=Color.WHITE
    hero.sprite.self_modulate=Color.WHITE
    hero.sprite.offset=Vector2(0,-180)
    hero.sprite.position=Vector2(0,29)
    hero.sprite.scale=Vector2.ONE*0.168
    hero.sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    hero.performer=Dancer.new()
    hero.performer.body=hero.sprite
    hero.performer.advance(Vector2.ZERO,0.0)

func _ready():
    engrave()
    effects.z_index=9
    effects.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    effects.draw.connect(paint)
    add_child(effects)
    var hud=CanvasLayer.new()
    hud.layer=4
    add_child(hud)
    for item in [banner,badge]:
        hud.add_child(item)
        item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        item.mouse_filter=Control.MOUSE_FILTER_IGNORE
        item.add_theme_font_size_override("font_size",11 if item==banner else 9)
        item.add_theme_constant_override("outline_size",4)
        item.modulate=Color("ffdf90")
    banner.size=Vector2(640,30)
    banner.position=Vector2(0,59)
    badge.size=Vector2(640,15)
    badge.position=Vector2(0,288)
    badge.position.y=270
    refresh()

var check_tome=0.0
func _process(delta):
    check_tome-=delta
    if check_tome<=0 and is_instance_valid(hero):
        check_tome=0.5
        refresh()

func choir():
    if evolved:return
    super.choir()
    if evolved and not Global.career.data.run.is_empty():
        Global.career.data.run.dies_irae=true
        Global.career.data.run.evolutions+=1
        Global.career.award(50)
