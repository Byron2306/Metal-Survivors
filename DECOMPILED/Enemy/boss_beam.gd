extends Area2D

@export var damage: int = 18
@export var duration: float = 1.2
@export var damage_interval: float = 0.15
@export var thickness: float = 28.0
@export var max_length: float = 1400.0
@export var arc_angle: float = deg_to_rad(18.0)
@export var sweep_time: float = 0.5

var _length: float = 900.0
var _damage_accum: float = 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _sprite: Sprite2D = $Sprite2D

func _ready() -> void :
    monitoring = true
    set_physics_process(false)

func setup(direction: Vector2, length: float = max_length, arc_up: bool = true) -> void :
    var dir: Vector2 = direction
    if dir == Vector2.ZERO:
        dir = Vector2.RIGHT
    _length = clamp(length, 120.0, max_length)
    _ensure_texture()
    rotation = dir.angle()
    _refresh_geometry()
    monitoring = true
    set_physics_process(true)
    var target_rot: float = rotation + arc_angle * (1.0 if arc_up else -1.0)
    var t: Tween = create_tween()
    t.tween_property(self, "rotation", target_rot, sweep_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    var hold_time: float = max(duration - sweep_time, 0.0)
    if hold_time > 0.0:
        t.tween_interval(hold_time)
    t.tween_callback(queue_free)
    _damage_overlaps()

func _physics_process(delta: float) -> void :
    _damage_accum += delta
    if _damage_accum >= damage_interval:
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
        target._on_hurt_box_hurt(damage, Vector2.ZERO, 0)

func _refresh_geometry() -> void :
    if _shape and _shape.shape is RectangleShape2D:
        var rect: RectangleShape2D = _shape.shape as RectangleShape2D
        rect.extents = Vector2(_length * 0.5, thickness * 0.5)
        _shape.position = Vector2(_length * 0.5, 0)
    if _sprite and _sprite.texture:
        var size: Vector2 = _sprite.texture.get_size()
        var base_len: float = float(max(size.x, 1.0))
        var base_thickness: float = float(max(size.y, 1.0))
        _sprite.centered = false
        _sprite.position = Vector2.ZERO
        _sprite.scale = Vector2(_length / base_len, thickness / base_thickness)
        _sprite.z_index = 30

        _sprite.self_modulate = Color(1.0, 0.5, 0.5, 1.0)

func _ensure_texture() -> void :
    if _sprite == null:
        return
    if _sprite.texture:
        return

    var img: Image = Image.create(512, 64, false, Image.FORMAT_RGBA8)

    var c_core: Color = Color(1.0, 0.85, 0.85, 1.0)
    var c_mid: Color = Color(1.0, 0.45, 0.45, 1.0)
    var c_edge: Color = Color(1.0, 0.3, 0.3, 0.6)
    for y: int in range(img.get_height()):
        var t: float = abs((float(y) / float(max(img.get_height() - 1, 1))) * 2.0 - 1.0)
        var col: Color
        if t < 0.3:
            col = c_core.lerp(c_mid, t / 0.3)
        else:
            col = c_mid.lerp(c_edge, (t - 0.3) / 0.7)
        for x: int in range(img.get_width()):
            img.set_pixel(x, y, col)
    var tex: ImageTexture = ImageTexture.create_from_image(img)
    _sprite.texture = tex
