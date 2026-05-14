extends Area2D

const SPIRIT_FRAMES: = [
    preload("res://Textures/spirit-recruit-0.png"), 
    preload("res://Textures/spirit-recruit-1.png"), 
    preload("res://Textures/spirit-recruit-2.png"), 
    preload("res://Textures/spirit-recruit-3.png"), 
    preload("res://Textures/spirit-recruit-4.png"), 
    preload("res://Textures/spirit-recruit-5.png"), 
    preload("res://Textures/spirit-recruit-6.png"), 
]

@onready var sprite: Sprite2D = $Sprite2D
@onready var glow: Sprite2D = get_node_or_null("Glow") as Sprite2D
@onready var lifetime: Timer = $Lifetime

var _target: Node2D
var _speed: float = 140.0
var _damage: int = 6
var _fear_duration: float = 2.0

var _velocity: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _glide_phase: float = 0.0

func _ready() -> void :
    collision_layer = 0
    collision_mask = 1
    body_entered.connect(_on_body_entered)
    _glide_phase = randf() * TAU
    if lifetime:
        lifetime.one_shot = true
        lifetime.timeout.connect( func(): queue_free())
        if lifetime.is_stopped():
            lifetime.start()

func setup(target: Node2D, damage: int, speed: float, fear_duration: float) -> void :
    _target = target
    _damage = damage
    _speed = speed
    _fear_duration = fear_duration

func _physics_process(delta: float) -> void :
    _t += delta
    if sprite:
        var idx: = int(_t * 14.0) % SPIRIT_FRAMES.size()
        sprite.texture = SPIRIT_FRAMES[idx]
        if glow:
            glow.texture = sprite.texture

    var desired: = Vector2.RIGHT
    if is_instance_valid(_target):
        desired = global_position.direction_to(_target.global_position)
    if desired == Vector2.ZERO:
        desired = Vector2.RIGHT
    desired = desired.normalized() * _speed

    _velocity = _velocity.lerp(desired, min(1.0, 6.5 * delta))

    var wobble: = Vector2.from_angle(_velocity.angle() + PI * 0.5) * (sin(_t * 7.0 + _glide_phase) * 10.0)
    global_position += _velocity * delta + wobble * delta
    rotation = _velocity.angle()

func _on_body_entered(body: Node) -> void :
    if not body:
        return
    if body.is_in_group("player"):
        if body.has_method("_on_hurt_box_hurt"):
            body._on_hurt_box_hurt(_damage, 0.0, 0.0)
        if body.has_method("apply_fear"):
            body.apply_fear(_fear_duration)
    queue_free()
