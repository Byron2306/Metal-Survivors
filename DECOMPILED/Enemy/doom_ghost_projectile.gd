extends Area2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var glow: Sprite2D = get_node_or_null("Glow") as Sprite2D
@onready var lifetime: Timer = $Lifetime

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 8
var _t: float = 0.0

var _origin: Vector2
var _angle: float = 0.0
var _radius: float = 0.0
var _radial_speed: float = 130.0
var _angular_speed: float = 7.5
var _use_spiral: bool = false
var _glide_phase: float = 0.0

func _ready() -> void :
    collision_layer = 0
    collision_mask = 1
    body_entered.connect(_on_body_entered)
    _origin = global_position
    _glide_phase = randf() * TAU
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
    _use_spiral = false

func setup_spiral(start_angle: float, damage: int, linear_speed: float, radial_speed: float, angular_speed: float, start_radius: float = 6.0, center: Vector2 = Vector2.INF) -> void :
    _damage = damage
    _origin = global_position if center == Vector2.INF else center
    _angle = start_angle
    _radius = max(start_radius, 0.0)
    _radial_speed = radial_speed
    _angular_speed = angular_speed
    _velocity = Vector2.from_angle(start_angle) * linear_speed
    _use_spiral = true

func _physics_process(delta: float) -> void :
    _t += delta
    if _use_spiral:

        _radius += _radial_speed * delta
        _angle += _angular_speed * delta
        var outward: = Vector2.from_angle(_angle)
        var wobble: = Vector2.from_angle(_angle + PI * 0.5) * (sin(_t * 6.0 + _glide_phase) * 7.0)

        _velocity = _velocity.lerp(outward * _velocity.length(), min(1.0, 2.5 * delta))
        global_position = _origin + outward * _radius + wobble
        rotation = (outward + wobble * 0.02).angle()
    else:
        global_position += _velocity * delta
        rotation = _velocity.angle()
    if sprite:

        sprite.frame = int(_t * 12.0) % 6
        if glow:
            glow.frame = sprite.frame

func _on_body_entered(body: Node) -> void :
    if body and body.is_in_group("player") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(_damage, 0.0, 0.0)
    queue_free()
