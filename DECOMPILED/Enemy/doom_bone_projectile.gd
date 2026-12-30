extends Area2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var lifetime: Timer = $Lifetime

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 10

func _ready() -> void :
    collision_layer = 0
    collision_mask = 1
    body_entered.connect(_on_body_entered)
    if lifetime:
        lifetime.one_shot = true
        lifetime.timeout.connect( func(): queue_free())
        if lifetime.is_stopped():
            lifetime.start()

func setup(dir: Vector2, damage: int, speed: float) -> void :
    _damage = damage
    var d: = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
    _velocity = d * speed
    rotation = d.angle()

func _physics_process(delta: float) -> void :
    global_position += _velocity * delta
    rotation += 6.0 * delta

func _on_body_entered(body: Node) -> void :
    if not body:
        return
    if body.is_in_group("player") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(_damage, 0.0, 0.0)
    queue_free()
