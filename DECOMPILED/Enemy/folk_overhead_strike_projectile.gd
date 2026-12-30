extends Area2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var lifetime: Timer = $Lifetime

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 14
var _t: float = 0.0

var _windup_left: float = 0.0
var _armed: bool = false

const FPS: float = 12.0
const FRAME_COUNT: int = 13

func _ready() -> void :
    z_index=15
    var briar=preload("res://Enemy/briar.gd").new()
    briar.drop=true
    add_child(briar)
    collision_layer = 0
    collision_mask = 1
    body_entered.connect(_on_body_entered)
    if lifetime:
        lifetime.one_shot = true
        lifetime.timeout.connect( func(): queue_free())
    if collision_shape:
        collision_shape.disabled = false


func setup(target_pos: Vector2, spawn_height: float, damage: int, speed: float, life: float = 2.0, windup: float = 0.65) -> void :
    _damage = damage
    _windup_left = max(windup, 0.0)
    _armed = false

    global_position = target_pos + Vector2(0.0, - abs(spawn_height))
    _velocity = Vector2.DOWN * speed
    rotation = _velocity.angle()
    if sprite:
        sprite.modulate = Color(1, 1, 1, 0.8) if _windup_left > 0.0 else Color.WHITE
    if collision_shape:
        collision_shape.disabled = _windup_left > 0.0
    if lifetime:
        lifetime.wait_time = max(life + _windup_left, 0.05)
        lifetime.start()

func _physics_process(delta: float) -> void :
    _t += delta
    if _windup_left > 0.0:
        _windup_left -= delta
        if _windup_left <= 0.0:
            _armed = true
            if sprite:
                sprite.modulate = Color.WHITE
            if collision_shape:
                collision_shape.disabled = false
    else:
        global_position += _velocity * delta
    if sprite:
        sprite.frame = int(_t * FPS) % FRAME_COUNT

func _on_body_entered(body: Node) -> void :
    if not body or not body.is_in_group("player") or is_queued_for_deletion(): return
    if body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(_damage, _velocity.normalized(), 0)
    queue_free()
