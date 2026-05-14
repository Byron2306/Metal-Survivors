extends Area2D







@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var anim_timer: Timer = $AnimTimer

var damage: int = 15
var _current_frame: int = 1
var _has_hit: bool = false


var splash_textures: Array[Texture2D] = []

func _load_textures() -> void :
    for i in range(1, 15):
        var path: String = "res://Textures/splash (" + str(i) + ").png"
        var tex: Texture2D = load(path) as Texture2D
        if tex:
            splash_textures.append(tex)

func _ready() -> void :
    _load_textures()
    collision_layer = 0
    collision_mask = 1

    body_entered.connect(_on_body_entered)

    anim_timer.wait_time = 0.08
    anim_timer.timeout.connect(_on_anim_timer_timeout)
    anim_timer.start()


    if splash_textures.size() > 0:
        sprite.texture = splash_textures[0]

func setup(dmg: int) -> void :
    damage = dmg

func _on_anim_timer_timeout() -> void :
    if splash_textures.size() == 0:
        queue_free()
        return

    if _current_frame >= splash_textures.size():

        queue_free()
        return

    sprite.texture = splash_textures[_current_frame]
    _current_frame += 1

func _on_body_entered(body: Node2D) -> void :
    if _has_hit:
        return
    if body.is_in_group("player") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(damage, 0.0, 0.0)
        _has_hit = true
