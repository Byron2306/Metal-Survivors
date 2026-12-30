extends Area2D







const GUST_FRAMES: = [
    preload("res://Textures/wind1.png"), 
    preload("res://Textures/wind2.png"), 
    preload("res://Textures/wind3.png"), 
    preload("res://Textures/wind4.png"), 
    preload("res://Textures/wind5.png"), 
    preload("res://Textures/wind6.png"), 
    preload("res://Textures/wind7.png"), 
    preload("res://Textures/wind8.png"), 
    preload("res://Textures/wind9.png"), 
    preload("res://Textures/wind10.png")
]

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var anim_timer: Timer = $AnimTimer

var damage: int = 25
var direction: Vector2 = Vector2.RIGHT
var max_scale: float = 3.0
var _current_frame: int = 0
var _time_elapsed: float = 0.0
var _current_scale: float = 0.3
var _speed: float = 150.0
var _base_sprite_scale: Vector2 = Vector2.ONE
var _base_collision_radius: float = 40.0

func _ready() -> void :
    collision_layer = 0
    collision_mask = 1

    body_entered.connect(_on_body_entered)

    anim_timer.wait_time = 0.1
    anim_timer.timeout.connect(_on_anim_timer_timeout)
    anim_timer.start()


    if sprite and GUST_FRAMES.size() > 0:
        sprite.texture = GUST_FRAMES[0]


    if sprite:
        _base_sprite_scale = sprite.scale
    var shape: = collision.shape as CircleShape2D
    if shape:
        _base_collision_radius = shape.radius
    _current_scale = 0.3
    _apply_scale()

func setup(dir: Vector2, dmg: int, max_scl: float) -> void :
    direction = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
    damage = dmg

    max_scale = clamp(max_scl, 0.5, 1.8)


    rotation = direction.angle()

func _physics_process(delta: float) -> void :
    _time_elapsed += delta


    position += direction * _speed * delta


    if _current_scale < max_scale:
        var growth_rate: = 0.5 + _time_elapsed * 1.5
        _current_scale = min(_current_scale + growth_rate * delta, max_scale)
        _apply_scale()

func _apply_scale() -> void :

    if sprite:
        sprite.scale = _base_sprite_scale * _current_scale

    var shape: = collision.shape as CircleShape2D
    if shape:
        shape.radius = _base_collision_radius * _current_scale

func _on_anim_timer_timeout() -> void :
    _current_frame += 1

    if _current_frame >= GUST_FRAMES.size():

        if _current_scale >= max_scale * 0.95:
            queue_free()
            return
        _current_frame = 0

    if sprite:
        sprite.texture = GUST_FRAMES[_current_frame]

func _on_body_entered(body: Node2D) -> void :
    if body.is_in_group("player") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(damage, 0.0, 0.0)
