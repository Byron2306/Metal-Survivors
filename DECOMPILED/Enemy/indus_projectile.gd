extends Area2D




const PROJECTILE_FRAMES: Array[Texture2D] = [
    preload("res://Textures/Arcane_Effect_2.png"), 
    preload("res://Textures/Arcane_Effect_3.png"), 
    preload("res://Textures/Arcane_Effect_4.png"), 
    preload("res://Textures/Arcane_Effect_5.png"), 
    preload("res://Textures/Arcane_Effect_6.png"), 
    preload("res://Textures/Arcane_Effect_7.png"), 
]

var _target_pos: Vector2 = Vector2.ZERO
var _damage: int = 10
var _speed: float = 350.0
var _direction: Vector2 = Vector2.ZERO
var _started: bool = false
var _life: float = 0.0
const MAX_LIFE: float = 5.0

var _sprite: Sprite2D
var _frame_index: int = 0
var _frame_time: float = 0.0
const FRAME_DURATION: float = 0.1

func _ready() -> void :
    z_index = 150
    collision_layer = 0
    collision_mask = 1
    monitoring = true

    _setup_sprite()
    body_entered.connect(_on_body_entered)

func _setup_sprite() -> void :
    _sprite = Sprite2D.new()
    _sprite.name = "Sprite2D"
    add_child(_sprite)

    if PROJECTILE_FRAMES.size() > 0:
        _sprite.texture = PROJECTILE_FRAMES[0]
    _sprite.scale = Vector2(0.45, 0.45)


    var shape: = CollisionShape2D.new()
    var circle: = CircleShape2D.new()
    circle.radius = 24.0
    shape.shape = circle
    add_child(shape)

func setup(target_position: Vector2, damage: int, speed: float) -> void :
    _target_pos = target_position
    _damage = damage
    _speed = speed
    _direction = global_position.direction_to(_target_pos)


    if _sprite:
        _sprite.rotation = _direction.angle()

    _started = true

func _physics_process(delta: float) -> void :
    if not _started:
        return

    _life += delta
    if _life > MAX_LIFE:
        queue_free()
        return


    _frame_time += delta
    if _frame_time >= FRAME_DURATION:
        _frame_time = 0.0
        _frame_index = (_frame_index + 1) % PROJECTILE_FRAMES.size()
        if _sprite and PROJECTILE_FRAMES.size() > 0:
            _sprite.texture = PROJECTILE_FRAMES[_frame_index]


    global_position += _direction * _speed * delta

func _on_body_entered(body: Node2D) -> void :
    if body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(_damage, 0.0, Vector2.ZERO)
    queue_free()
