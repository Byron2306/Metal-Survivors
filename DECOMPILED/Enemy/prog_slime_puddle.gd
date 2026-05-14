extends Area2D




const PUDDLE_FRAMES: Array[Texture2D] = [
    preload("res://Textures/puddle1 (1).png"), 
    preload("res://Textures/puddle1 (2).png"), 
    preload("res://Textures/puddle1 (3).png"), 
    preload("res://Textures/puddle1 (4).png"), 
]

var _damage: int = 8
var _duration: float = 4.0
var _life: float = 0.0
var _damage_interval: float = 0.5
var _damage_accum: float = 0.0
var _frame_index: int = 0
var _frame_time: float = 0.0
const FRAME_DURATION: float = 0.15

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void :
    z_index = 10
    collision_layer = 0
    collision_mask = 1
    monitoring = true

    _setup_visuals()

    body_entered.connect(_on_body_entered)

func _setup_visuals() -> void :

    if not _sprite:
        _sprite = Sprite2D.new()
        _sprite.name = "Sprite2D"
        add_child(_sprite)


    if PUDDLE_FRAMES.size() > 0:
        _sprite.texture = PUDDLE_FRAMES[0]
    _sprite.scale = Vector2(0.3, 0.3)


    _sprite.self_modulate = Color(0.6, 1.0, 0.5, 0.9)


    if not _shape:
        _shape = CollisionShape2D.new()
        _shape.name = "CollisionShape2D"
        add_child(_shape)

    var circle: = CircleShape2D.new()
    circle.radius = 40.0
    _shape.shape = circle

func setup(damage: int, duration: float) -> void :
    _damage = damage
    _duration = duration
    _life = 0.0

func _physics_process(delta: float) -> void :
    _life += delta


    _frame_time += delta
    if _frame_time >= FRAME_DURATION:
        _frame_time = 0.0
        _frame_index = (_frame_index + 1) % PUDDLE_FRAMES.size()
        if _sprite and PUDDLE_FRAMES.size() > 0:
            _sprite.texture = PUDDLE_FRAMES[_frame_index]

    if _life >= _duration:

        var fade_time: = 0.5
        if _life >= _duration + fade_time:
            queue_free()
            return
        var alpha: = 1.0 - ((_life - _duration) / fade_time)
        if _sprite:
            _sprite.self_modulate.a = alpha * 0.9
        return


    _damage_accum += delta
    if _damage_accum >= _damage_interval:
        _damage_accum = 0.0
        _damage_overlaps()

func _damage_overlaps() -> void :
    for body in get_overlapping_bodies():
        _damage_player(body)
    for area in get_overlapping_areas():
        var target: Node = area
        if area and area.get_parent() and area.get_parent().is_in_group("player"):
            target = area.get_parent()
        _damage_player(target)

func _damage_player(target: Node) -> void :
    if target and target.has_method("_on_hurt_box_hurt"):
        target._on_hurt_box_hurt(_damage, Vector2.ZERO, 0)

func _on_body_entered(body: Node) -> void :
    _damage_player(body)
