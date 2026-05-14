extends Area2D






@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var damage_timer: Timer = $DamageTimer

var damage: int = 12
var duration: float = 5.0
var _lifetime: float = 5.0
var _frame: int = 1
var _frame_time: float = 0.0
var _frame_duration: float = 0.1
var _player_in_zone: Node2D = null


var flame_textures: Array[Texture2D] = []

func _ready() -> void :
    _load_flame_textures()
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)
    damage_timer.timeout.connect(_on_damage_timer_timeout)
    damage_timer.wait_time = 0.5
    damage_timer.start()
    set_collision_layer_value(1, false)
    set_collision_mask_value(1, true)

    if flame_textures.size() > 0:
        sprite.texture = flame_textures[0]

func _load_flame_textures() -> void :
    for i in range(1, 11):
        var path: String = "res://Textures/flame (" + str(i) + ").png"
        var tex: Texture2D = load(path) as Texture2D
        if tex:
            flame_textures.append(tex)

func setup(dmg: int, dur: float) -> void :
    damage = dmg
    duration = dur
    _lifetime = dur

func _physics_process(delta: float) -> void :

    _frame_time += delta
    if _frame_time >= _frame_duration:
        _frame_time = 0.0
        _frame = (_frame % 10) + 1
        var idx: int = _frame - 1
        if idx >= 0 and idx < flame_textures.size():
            sprite.texture = flame_textures[idx]


    _lifetime -= delta
    if _lifetime <= 0:
        queue_free()
    elif _lifetime < 1.0:

        var alpha_val: float = _lifetime
        modulate.a = alpha_val

func _on_body_entered(body: Node2D) -> void :
    if body.is_in_group("player"):
        _player_in_zone = body

func _on_body_exited(body: Node2D) -> void :
    if body == _player_in_zone:
        _player_in_zone = null

func _on_damage_timer_timeout() -> void :
    if _player_in_zone and is_instance_valid(_player_in_zone):
        if _player_in_zone.has_method("_on_hurt_box_hurt"):
            _player_in_zone._on_hurt_box_hurt(damage, 0.0, Vector2.ZERO)
