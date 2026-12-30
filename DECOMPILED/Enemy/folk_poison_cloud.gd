extends Area2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var lifetime: Timer = $Lifetime

var _velocity: Vector2 = Vector2.ZERO
var _poison_duration: float = 4.0
var _t: float = 0.0

const FPS: float = 12.0
const FRAME_COUNT: int = 16

func _ready() -> void :
    collision_layer = 0
    collision_mask = 1
    body_entered.connect(_on_body_entered)
    if lifetime:
        lifetime.one_shot = true
        lifetime.timeout.connect( func(): queue_free())

func setup(direction: Vector2, poison_duration: float = 4.0, speed: float = 90.0, life: float = 2.8) -> void :
    _poison_duration = max(poison_duration, 0.05)
    var dir: = direction
    if dir == Vector2.ZERO:
        dir = Vector2.RIGHT
    _velocity = dir.normalized() * speed
    if sprite:
        sprite.flip_h = _velocity.x < 0.0
    if lifetime:
        lifetime.wait_time = max(life, 0.05)
        if lifetime.is_stopped():
            lifetime.start()

func _physics_process(delta: float) -> void :
    _t += delta
    global_position += _velocity * delta
    if sprite:
        sprite.frame = int(_t * FPS) % FRAME_COUNT

func _on_body_entered(body: Node) -> void :
    if body == null:
        return
    if not body.is_in_group("player"):
        return
    if body.has_method("apply_poison"):
        body.apply_poison(_poison_duration)
    queue_free()
