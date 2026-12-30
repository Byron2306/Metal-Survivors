extends Area2D

@export var speed: float = 160.0
@export var damage: int = 6
@export var lifetime: float = 6.0
@export var align_to_velocity: bool = true
@export var glow_color: Color = Color(1.0, 0.89, 0.89, 0.6)
@export var glow_scale: float = 0.6

var velocity: Vector2 = Vector2.RIGHT * 160.0
var homing_target: Node2D = null
var homing_turn_rate: float = 0.0
var max_speed: float = 160.0
var _timer_started: bool = false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var glow_anim: AnimatedSprite2D = $Glow

func _ready() -> void :
    connect("body_entered", Callable(self, "_on_body_entered"))
    connect("area_entered", Callable(self, "_on_area_entered"))
    if lifetime > 0.0 and not _timer_started:
        _start_lifetime_timer()
    if anim and anim.sprite_frames:
        anim.play()
    _apply_glow_material()

func setup(frames: Array, start_direction: Vector2, speed_value: float, damage_value: int, target: Node2D = null, homing_strength: float = 0.0, align: bool = true, life: float = 6.0, scale_mult: float = 1.0, animation_name: String = "phase1") -> void :
    damage = damage_value
    speed = speed_value
    max_speed = speed_value
    lifetime = life
    homing_turn_rate = homing_strength
    homing_target = target
    align_to_velocity = align
    var dir: = start_direction
    if dir == Vector2.ZERO:
        dir = Vector2.RIGHT
    velocity = dir.normalized() * speed_value
    if scale_mult != 1.0:
        scale = Vector2.ONE * scale_mult
    _set_frames(frames, animation_name)
    if anim and anim.sprite_frames:
        anim.play(animation_name)
    if glow_anim and glow_anim.sprite_frames:
        glow_anim.play(animation_name)
    if lifetime > 0.0 and not _timer_started:
        if is_inside_tree():
            _start_lifetime_timer()
        else:
            call_deferred("_start_lifetime_timer")

func _set_frames(frames: Array, anim_name: String = "fly") -> void :
    if frames.is_empty():
        return
    if anim == null:
        return
    var sprite_frames: = SpriteFrames.new()
    sprite_frames.add_animation(anim_name)
    sprite_frames.set_animation_speed(anim_name, 12.0)
    for tex in frames:
        if tex:
            sprite_frames.add_frame(anim_name, tex)
    anim.sprite_frames = sprite_frames
    anim.animation = anim_name
    if glow_anim:
        var glow_frames: = SpriteFrames.new()
        glow_frames.add_animation(anim_name)
        glow_frames.set_animation_speed(anim_name, 12.0)
        for tex in frames:
            if tex:
                glow_frames.add_frame(anim_name, tex)
        glow_anim.sprite_frames = glow_frames
        glow_anim.animation = anim_name

func _physics_process(delta: float) -> void :
    if homing_target and is_instance_valid(homing_target):
        var desired: = (homing_target.global_position - global_position).normalized()
        var blended: = velocity.normalized().lerp(desired, clamp(homing_turn_rate * delta, 0.0, 1.0)).normalized()
        velocity = blended * max_speed
    elif velocity.length() > max_speed:
        velocity = velocity.normalized() * max_speed
    position += velocity * delta
    if align_to_velocity and anim and velocity.length() > 0.01:
        anim.rotation = velocity.angle()

func _start_lifetime_timer() -> void :
    if _timer_started:
        return
    if not is_inside_tree():

        call_deferred("_start_lifetime_timer")
        return
    var t: = Timer.new()
    t.wait_time = lifetime
    t.one_shot = true
    t.timeout.connect(queue_free)
    add_child(t)
    t.start()
    _timer_started = true

func _apply_glow_material() -> void :
    if glow_anim == null:
        return
    glow_anim.scale = Vector2.ONE * glow_scale
    var mat: = CanvasItemMaterial.new()
    mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    glow_anim.material = mat
    glow_anim.modulate = glow_color

func _on_body_entered(body: Node) -> void :
    if body == null:
        return
    if body.is_in_group("enemy"):
        return
    if body.is_in_group("player"):
        _damage_player(body)

func _on_area_entered(area: Area2D) -> void :
    if area == null:
        return
    if area.is_in_group("enemy"):
        return
    var target: Node = area
    if area.get_parent() and area.get_parent().is_in_group("player"):
        target = area.get_parent()
    if target.is_in_group("player"):
        _damage_player(target)

func _damage_player(target: Node) -> void :
    if target and target.has_method("_on_hurt_box_hurt"):
        target._on_hurt_box_hurt(damage, velocity.normalized(), 0)
    queue_free()
