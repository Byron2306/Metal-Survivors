extends Area2D




const AURA_FRAMES: Array[Texture2D] = [
    preload("res://Textures/cyber (1).png"), 
    preload("res://Textures/cyber (2).png"), 
    preload("res://Textures/cyber (3).png"), 
    preload("res://Textures/cyber (4).png"), 
    preload("res://Textures/cyber (5).png"), 
    preload("res://Textures/cyber (6).png"), 
    preload("res://Textures/cyber (7).png"), 
    preload("res://Textures/cyber (8).png"), 
    preload("res://Textures/cyber (9).png"), 
    preload("res://Textures/cyber (10).png"), 
    preload("res://Textures/cyber (11).png"), 
    preload("res://Textures/cyber (12).png"), 
    preload("res://Textures/cyber (13).png"), 
    preload("res://Textures/cyber (14).png"), 
    preload("res://Textures/cyber (15).png"), 
    preload("res://Textures/cyber (16).png"), 
    preload("res://Textures/cyber (17).png"), 
    preload("res://Textures/cyber (18).png"), 
    preload("res://Textures/cyber (19).png"), 
    preload("res://Textures/cyber (20).png"), 
    preload("res://Textures/cyber (21).png"), 
    preload("res://Textures/cyber (22).png"), 
    preload("res://Textures/cyber (23).png"), 
    preload("res://Textures/cyber (24).png"), 
    preload("res://Textures/cyber (25).png"), 
]

var _damage: int = 15
var _grow_time: float = 2.0
var _max_radius: float = 400.0
var _life: float = 0.0
var _started: bool = false
var _has_hit_player: bool = false

var _sprite: Sprite2D
var _shape: CollisionShape2D
var _circle_shape: CircleShape2D
var _current_scale: float = 0.1
var _base_sprite_scale: float = 0.2

var _frame_index: int = 0
var _frame_time: float = 0.0
const FRAME_DURATION: float = 0.08

var _sfx_player: AudioStreamPlayer2D = null
var SFX_AURA: AudioStream = preload("res://Audio/SoundEffect/sc-dark-energy-42466.mp3")

func _ready() -> void :
    z_index = 100
    collision_layer = 0
    collision_mask = 1
    monitoring = true

    _setup_visuals()
    _setup_sound()
    body_entered.connect(_on_body_entered)

func _setup_sound() -> void :
    _sfx_player = AudioStreamPlayer2D.new()
    _sfx_player.stream = SFX_AURA
    add_child(_sfx_player)
    _sfx_player.play()

func _setup_visuals() -> void :
    _sprite = Sprite2D.new()
    _sprite.name = "Sprite2D"
    add_child(_sprite)

    if AURA_FRAMES.size() > 0:
        _sprite.texture = AURA_FRAMES[0]
    _sprite.scale = Vector2(_base_sprite_scale * _current_scale, _base_sprite_scale * _current_scale)
    _sprite.modulate = Color(0.4, 0.8, 1.0, 0.7)


    _shape = CollisionShape2D.new()
    _circle_shape = CircleShape2D.new()
    _circle_shape.radius = 20.0
    _shape.shape = _circle_shape
    add_child(_shape)

func setup(damage: int, grow_time: float, max_radius: float) -> void :
    _damage = damage
    _grow_time = grow_time
    _max_radius = max_radius
    _started = true

func _physics_process(delta: float) -> void :
    if not _started:
        return

    _life += delta


    _frame_time += delta
    if _frame_time >= FRAME_DURATION:
        _frame_time = 0.0
        _frame_index = (_frame_index + 1) % AURA_FRAMES.size()
        if _sprite and AURA_FRAMES.size() > 0:
            _sprite.texture = AURA_FRAMES[_frame_index]

    if _life < _grow_time:

        var progress: float = _life / _grow_time
        _current_scale = lerpf(0.1, 1.0, progress)


        var radius: float = lerpf(20.0, _max_radius, progress)
        if _circle_shape:
            _circle_shape.radius = radius


        if _sprite:
            var sprite_scale: float = _base_sprite_scale * _current_scale * (_max_radius / 100.0)
            _sprite.scale = Vector2(sprite_scale, sprite_scale)

            var alpha: float = lerpf(0.3, 0.7, progress)
            _sprite.modulate = Color(0.4, 0.8, 1.0, alpha)
    else:

        var fade_progress: float = (_life - _grow_time) / 0.5
        if fade_progress >= 1.0:
            if _sfx_player:
                _sfx_player.stop()
            queue_free()
            return

        if _sprite:
            var alpha: float = lerpf(0.7, 0.0, fade_progress)
            _sprite.modulate = Color(0.4, 0.8, 1.0, alpha)

func _on_body_entered(body: Node2D) -> void :
    if _has_hit_player:
        return
    if body.has_method("_on_hurt_box_hurt"):
        _has_hit_player = true
        body._on_hurt_box_hurt(_damage, 0.0, Vector2.ZERO)
