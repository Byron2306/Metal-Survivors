extends Area2D







@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var anim_timer: Timer = $AnimTimer

var damage: int = 30
var travel_distance: float = 1500.0
var speed: float = 300.0
var _traveled: float = 0.0
var _current_frame: int = 1
var _players_hit: Array[Node2D] = []


var wave_textures: Array[Texture2D] = []

func _load_textures() -> void :
    for i in range(1, 14):
        var path: String = "res://Textures/wave (" + str(i) + ").png"
        var tex: Texture2D = load(path) as Texture2D
        if tex:
            wave_textures.append(tex)

func _ready() -> void :
    _load_textures()
    collision_layer = 0
    collision_mask = 1

    body_entered.connect(_on_body_entered)

    anim_timer.wait_time = 0.08
    anim_timer.timeout.connect(_on_anim_timer_timeout)
    anim_timer.start()


    if wave_textures.size() > 0:
        sprite.texture = wave_textures[0]

func setup(dmg: int, travel_dist: float) -> void :
    damage = dmg
    travel_distance = travel_dist

func _physics_process(delta: float) -> void :

    var move_amount: float = speed * delta
    position.x += move_amount
    _traveled += move_amount

    if _traveled >= travel_distance:
        queue_free()

func _on_anim_timer_timeout() -> void :
    if wave_textures.size() == 0:
        return
    _current_frame = (_current_frame % wave_textures.size())
    sprite.texture = wave_textures[_current_frame]
    _current_frame += 1

func _on_body_entered(body: Node2D) -> void :

    if body in _players_hit:
        return
    if body.is_in_group("player") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(damage, 0.0, 0.0)
        _players_hit.append(body)
