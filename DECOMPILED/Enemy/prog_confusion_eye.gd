extends Area2D





const EYE_FRAMES: Array[Texture2D] = [
    preload("res://Textures/eye (1).png"), 
    preload("res://Textures/eye (2).png"), 
    preload("res://Textures/eye (3).png"), 
    preload("res://Textures/eye (4).png"), 
]

var _confusion_duration: float = 5.0
var _grow_time: float = 2.5
var _final_scale: float = 3.0

var _life: float = 0.0
var _started: bool = false
var _current_scale: float = 0.3
var _pulse_t: float = 0.0
var _aura_active: bool = false
var _confused_player: Node = null
var _frame_index: int = 0
var _frame_time: float = 0.0
const FRAME_DURATION: float = 0.2

const PURPLE_AURA: = Color(0.4, 0.1, 0.6, 0.7)

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _aura_sprite: Sprite2D = $AuraSprite

func _ready() -> void :
    z_index = 150
    collision_layer = 0
    collision_mask = 1
    monitoring = true

    _setup_visuals()

    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)

func _setup_visuals() -> void :

    if not _sprite:
        _sprite = Sprite2D.new()
        _sprite.name = "Sprite2D"
        add_child(_sprite)


    if EYE_FRAMES.size() > 0:
        _sprite.texture = EYE_FRAMES[0]

    _sprite.scale = Vector2(0.15 * _current_scale, 0.15 * _current_scale)


    if not _aura_sprite:
        _aura_sprite = Sprite2D.new()
        _aura_sprite.name = "AuraSprite"
        add_child(_aura_sprite)
        _aura_sprite.z_index = -1


    var img: = Image.create(128, 128, false, Image.FORMAT_RGBA8)
    var center: = Vector2(64, 64)
    for y: int in range(128):
        for x: int in range(128):
            var dist: = Vector2(x, y).distance_to(center)
            var t: float = clampf(dist / 64.0, 0.0, 1.0)
            var alpha: float = (1.0 - t) * 0.6
            var col: = Color(PURPLE_AURA.r, PURPLE_AURA.g, PURPLE_AURA.b, alpha)
            img.set_pixel(x, y, col)
    var aura_tex: = ImageTexture.create_from_image(img)
    _aura_sprite.texture = aura_tex
    _aura_sprite.scale = Vector2(0.5, 0.5)
    _aura_sprite.self_modulate = Color(1, 1, 1, 0)


    if not _shape:
        _shape = CollisionShape2D.new()
        _shape.name = "CollisionShape2D"
        add_child(_shape)

    var circle: = CircleShape2D.new()
    circle.radius = 20.0
    _shape.shape = circle

func setup(confusion_duration: float, grow_time: float, final_scale: float) -> void :
    _confusion_duration = confusion_duration
    _grow_time = grow_time
    _final_scale = final_scale
    _life = 0.0
    _current_scale = 0.3
    _started = true

func _physics_process(delta: float) -> void :
    if not _started:
        return

    _life += delta
    _pulse_t += delta


    _frame_time += delta
    if _frame_time >= FRAME_DURATION:
        _frame_time = 0.0
        _frame_index = (_frame_index + 1) % EYE_FRAMES.size()
        if _sprite and EYE_FRAMES.size() > 0:
            _sprite.texture = EYE_FRAMES[_frame_index]


    if _life < _grow_time:
        var progress: float = _life / _grow_time
        _current_scale = lerpf(0.3, _final_scale, progress)


        var aura_alpha: float = progress * 0.7
        if _aura_sprite:
            _aura_sprite.self_modulate = Color(1, 1, 1, aura_alpha)
            var aura_scale: float = lerpf(1.0, _final_scale * 1.5, progress)
            _aura_sprite.scale = Vector2(aura_scale, aura_scale)


        if progress > 0.3:
            _aura_active = true
    else:

        _aura_active = true


        var pulse: float = sin(_pulse_t * 4.0) * 0.1
        var pulse_scale: float = _final_scale + pulse
        _current_scale = pulse_scale

        if _aura_sprite:
            var aura_pulse: float = sin(_pulse_t * 3.0) * 0.15
            _aura_sprite.self_modulate = Color(1, 1, 1, 0.5 + aura_pulse)
            var aura_scale: float = _final_scale * 1.5 + aura_pulse * 2.0
            _aura_sprite.scale = Vector2(aura_scale, aura_scale)


    if _sprite:
        var scaled: float = 0.15 * _current_scale
        _sprite.scale = Vector2(scaled, scaled)


    if _shape and _shape.shape is CircleShape2D:
        var base_radius: = 20.0
        (_shape.shape as CircleShape2D).radius = base_radius * _current_scale * 1.5


    if _aura_active:
        _check_player_in_aura()


    var total_life: = _grow_time + 4.0
    if _life > total_life:
        var fade_time: = 1.0
        if _life > total_life + fade_time:
            _clear_confusion()
            queue_free()
            return
        var alpha: float = 1.0 - ((_life - total_life) / fade_time)
        if _sprite:
            _sprite.self_modulate.a = alpha
        if _aura_sprite:
            _aura_sprite.self_modulate.a = alpha * 0.5

func _check_player_in_aura() -> void :
    for body in get_overlapping_bodies():
        if body.is_in_group("player"):
            _apply_confusion(body)

func _on_body_entered(body: Node) -> void :
    if body.is_in_group("player") and _aura_active:
        _apply_confusion(body)

func _on_body_exited(body: Node) -> void :

    pass

func _apply_confusion(target: Node) -> void :
    if _confused_player != null:
        return

    _confused_player = target

    if target.has_method("apply_confusion"):
        target.apply_confusion(_confusion_duration)
    elif target.has_meta("_confusion_active") == false:

        target.set("_confusion_active", true)
        target.set_meta("_confusion_token", randi())


        var timer: = get_tree().create_timer(_confusion_duration)
        var token: int = target.get_meta("_confusion_token")
        timer.timeout.connect( func():
            if is_instance_valid(target) and target.get_meta("_confusion_token", -1) == token:
                target.set("_confusion_active", false)
        )

func _clear_confusion() -> void :

    pass
