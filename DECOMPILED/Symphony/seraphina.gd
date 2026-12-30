extends "res://Player/player.gd"
const Plates=preload("res://Symphony/art.gd")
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

func _ready() -> void:
    cases.free()
    cases=preload("res://Symphony/case.gd").new()
    super._ready()

func _apply_character_attributes() -> void:
    if not get_parent().singer:
        super._apply_character_attributes()
        return
    opening=[]
    spell_size+=0.12
    effect_duration_multiplier+=0.1
    maxhp=maxi(1,int(maxhp*0.95))
    hp=mini(hp,maxhp)
    sprite.hframes=1
    sprite.vframes=1
    sprite.frame=0
    sprite.modulate=Color.WHITE
    sprite.self_modulate=Color.WHITE
    sprite.offset=Vector2(0,-180)
    sprite.position=Vector2(0,29)
    sprite.scale=Vector2.ONE*0.168
    sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    performer=Dancer.new()
    performer.body=sprite
    performer.advance(Vector2.ZERO,0.0)

func _play_voice(_cue:String)->void:
    if not get_parent().singer:super._play_voice(_cue)

func _on_boss_defeated():
    if Global.career.data.run.is_empty(): return
    super._on_boss_defeated()
    lblResult.text="The choir is free"
    get_parent().say("SERAPHINA","A hundred years of applause. Listen to them breathe.",10)

func _on_btn_menu_click_end():
    if not get_parent().host:
        super._on_btn_menu_click_end()
        return
    get_tree().paused=false
    get_parent().leave()

func _on_pause_quit()->void:
    if not get_parent().host:
        super._on_pause_quit()
        return
    get_tree().paused=false
    get_parent().leave()
