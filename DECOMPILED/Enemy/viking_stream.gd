extends Area2D







@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var anim_timer: Timer = $AnimTimer
@onready var lifetime_timer: Timer = $LifetimeTimer

var direction: Vector2 = Vector2.RIGHT
var damage: int = 10
var duration: float = 4.0
var _time_elapsed: float = 0.0
var _base_angle: float = 0.0
var _current_frame: int = 1
var _setup_done: bool = false
var _facing_right: bool = true


var stream_textures: Array[Texture2D] = []

func _load_textures() -> void :
    for i in range(1, 8):
        var path: String = "res://Textures/stream (" + str(i) + ").png"
        var tex: Texture2D = load(path) as Texture2D
        if tex:
            stream_textures.append(tex)

func set_aim(dir: Vector2) -> void :
    if dir == Vector2.ZERO:
        return
    direction = dir.normalized()
    _base_angle = direction.angle()

func _ready() -> void :
    _load_textures()
    collision_layer = 0
    collision_mask = 1

    body_entered.connect(_on_body_entered)

    anim_timer.wait_time = 0.1
    anim_timer.timeout.connect(_on_anim_timer_timeout)
    anim_timer.start()

    lifetime_timer.one_shot = true
    lifetime_timer.timeout.connect(_on_lifetime_timeout)


    if stream_textures.size() > 0:
        sprite.texture = stream_textures[0]

    if _setup_done:
        rotation = _base_angle
        lifetime_timer.wait_time = duration
        lifetime_timer.start()

func setup(dir: Vector2, dmg: int, dur: float, facing_right: bool = true) -> void :
    direction = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
    damage = dmg
    duration = dur
    _facing_right = facing_right
    _base_angle = direction.angle()
    _setup_done = true


    if not _facing_right:
        sprite.flip_v = true

    if is_inside_tree() and lifetime_timer:
        rotation = _base_angle
        lifetime_timer.wait_time = duration
        lifetime_timer.start()

func _physics_process(delta: float) -> void :
    _time_elapsed += delta


    var arch_offset: = sin(_time_elapsed * 2.0) * 0.4
    rotation = _base_angle + arch_offset

func _on_anim_timer_timeout() -> void :
    if stream_textures.size() == 0:
        return
    _current_frame = (_current_frame % stream_textures.size())
    sprite.texture = stream_textures[_current_frame]
    _current_frame += 1

func _on_body_entered(body: Node2D) -> void :
    if body.is_in_group("player") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(damage, 0.0, 0.0)

func _on_lifetime_timeout() -> void :
    queue_free()
