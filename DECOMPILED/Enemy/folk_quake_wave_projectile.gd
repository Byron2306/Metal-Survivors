extends Area2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var lifetime: Timer = $Lifetime

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 10
var _t: float = 0.0

const FPS: float = 12.0
const FRAME_COUNT: int = 13

func _ready() -> void :
    z_index=15
    var briar=preload("res://Enemy/briar.gd").new()
    briar.drop=false
    add_child(briar)
    collision_layer = 0
    collision_mask = 1
    body_entered.connect(_on_body_entered)
    if lifetime:
        lifetime.one_shot = true
        lifetime.timeout.connect( func(): queue_free())

func setup(direction: Vector2, damage: int, speed: float, life: float = 2.8) -> void :
    _damage = damage
    var dir: = direction
    if dir == Vector2.ZERO:
        dir = Vector2.RIGHT
    _velocity = dir.normalized() * speed
    rotation = _velocity.angle()
    if sprite:
        sprite.flip_h = false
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
    if not body or not body.is_in_group("player") or is_queued_for_deletion(): return
    if body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(_damage, _velocity.normalized(), 0)
    queue_free()
