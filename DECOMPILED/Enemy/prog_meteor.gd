extends Node2D




const ExplosionScene: PackedScene = preload("res://Enemy/missile_explosion.tscn")

const METEOR_FRAMES: Array[Texture2D] = [
    preload("res://Textures/meteor (1).png"), 
    preload("res://Textures/meteor (2).png"), 
    preload("res://Textures/meteor (3).png"), 
]

var _target_pos: Vector2 = Vector2.ZERO
var _damage: int = 12
var _fall_speed: float = 600.0
var _impact_sfx: AudioStream
var _started: bool = false
var _sprite: Sprite2D
var _anim_player: AnimationPlayer
var _frame_index: int = 0
var _frame_time: float = 0.0
const FRAME_DURATION: float = 0.1

func _ready() -> void :
    z_index = 200
    _setup_sprite()

func _setup_sprite() -> void :

    _sprite = Sprite2D.new()
    _sprite.name = "MeteorSprite"
    add_child(_sprite)


    if METEOR_FRAMES.size() > 0:
        _sprite.texture = METEOR_FRAMES[0]
    _sprite.scale = Vector2(0.5, 0.5)

func setup(target_position: Vector2, damage: int, fall_speed: float, impact_sound: AudioStream) -> void :
    _target_pos = target_position
    _damage = damage
    _fall_speed = fall_speed
    _impact_sfx = impact_sound


    var viewport: = get_viewport()
    var spawn_y: = -100.0
    if viewport:
        var cam: = viewport.get_camera_2d()
        if cam:
            var half_h: = viewport.get_visible_rect().size.y * 0.5
            spawn_y = cam.global_position.y - half_h - 80.0

    global_position = Vector2(_target_pos.x, spawn_y)
    _started = true

func _physics_process(delta: float) -> void :
    if not _started:
        return


    _frame_time += delta
    if _frame_time >= FRAME_DURATION:
        _frame_time = 0.0
        _frame_index = (_frame_index + 1) % METEOR_FRAMES.size()
        if _sprite and METEOR_FRAMES.size() > 0:
            _sprite.texture = METEOR_FRAMES[_frame_index]


    var dir: = global_position.direction_to(_target_pos)
    var dist: = global_position.distance_to(_target_pos)
    var move_dist: = _fall_speed * delta

    if move_dist >= dist:

        global_position = _target_pos
        _on_impact()
    else:
        global_position += dir * move_dist

func _on_impact() -> void :

    if _impact_sfx:
        var sfx: = AudioStreamPlayer2D.new()
        sfx.stream = _impact_sfx
        sfx.autoplay = true
        if get_parent():
            get_parent().add_child(sfx)
            sfx.global_position = global_position
            sfx.finished.connect(sfx.queue_free)


    if ExplosionScene:
        var explosion: Node = ExplosionScene.instantiate()
        if explosion:
            explosion.global_position = global_position
            explosion.set("damage", _damage)
            if get_parent():
                get_parent().add_child(explosion)

    queue_free()
