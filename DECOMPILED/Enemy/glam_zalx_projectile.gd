extends Area2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var lifetime: Timer = $Lifetime

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 8
var _t: float = 0.0

const FPS: float = 12.0

func _ready() -> void :
    collision_layer = 0
    collision_mask = 1
    body_entered.connect(_on_body_entered)
    if lifetime:
        lifetime.timeout.connect( func(): queue_free())

func setup(direction: Vector2, damage: int, speed: float, life: float = 4.0) -> void :
    _damage = damage
    _velocity = direction.normalized() * speed
    if direction == Vector2.ZERO:
        _velocity = Vector2.RIGHT * speed
    if lifetime:
        lifetime.wait_time = max(life, 0.05)
        lifetime.start()

func _physics_process(delta: float) -> void :
    _t += delta
    global_position += _velocity * delta
    if sprite:
        var total: int = max(sprite.hframes * sprite.vframes, 1)
        sprite.frame = int(_t * FPS) % total

func _on_body_entered(body: Node) -> void :
    if body and body.is_in_group("player") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(_damage, _velocity.normalized(), 0)
    queue_free()
