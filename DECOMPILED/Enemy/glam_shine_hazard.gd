extends Area2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var lifetime: Timer = $Lifetime

var _damage: int = 10
var _t: float = 0.0
var _inside: bool = false
var _tick_accum: float = 0.0

const FPS: float = 12.0
const TICK_RATE: float = 0.35

func _ready() -> void :
    collision_layer = 0
    collision_mask = 1
    body_entered.connect( func(body: Node):
        if body and body.is_in_group("player"):
            _inside = true
    )
    body_exited.connect( func(body: Node):
        if body and body.is_in_group("player"):
            _inside = false
    )
    if lifetime:
        lifetime.timeout.connect( func(): queue_free())

func setup(damage: int, life: float = 4.0) -> void :
    _damage = damage
    if lifetime:
        lifetime.wait_time = max(life, 0.05)
        lifetime.start()

func _physics_process(delta: float) -> void :
    _t += delta
    if sprite:
        var total: int = max(sprite.hframes * sprite.vframes, 1)
        sprite.frame = int(_t * FPS) % total

    if _inside:
        _tick_accum += delta
        if _tick_accum >= TICK_RATE:
            _tick_accum = 0.0
            var p: = get_tree().get_first_node_in_group("player") as Node
            if p and p.has_method("_on_hurt_box_hurt"):
                p._on_hurt_box_hurt(_damage, Vector2.ZERO, 0)
