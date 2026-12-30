extends Area2D

const ExplosionScene: PackedScene = preload("res://Enemy/missile_explosion.tscn")

@export var speed: float = 300.0
@export var damage: int = 0
@export var explosion_damage: int = 24
@export var lifetime: float = 6.0
@export var align_to_velocity: bool = true
@export var impact_stream: AudioStream

var velocity: Vector2 = Vector2.RIGHT * 300.0
var max_speed: float = 300.0
var _timer_started: bool = false
var _exploded: bool = false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var glow: AnimatedSprite2D = $Glow
@onready var smoke: CPUParticles2D = $SmokeTrail
@onready var impact_player: AudioStreamPlayer2D = $SfxImpact

func _ready() -> void :
    connect("body_entered", Callable(self, "_on_body_entered"))
    connect("area_entered", Callable(self, "_on_area_entered"))
    if anim and anim.sprite_frames:
        anim.play()
    if glow and glow.sprite_frames:
        glow.play()
    _apply_glow_material()
    if smoke:
        smoke.emitting = true
    if lifetime > 0.0 and not _timer_started:
        _start_lifetime_timer()

func setup(frames: Array, start_direction: Vector2, speed_value: float, damage_value: int, explosion_damage_value: int, life: float = 6.0, align: bool = true, scale_mult: float = 1.0, impact_stream_override: AudioStream = null) -> void :
    damage = 0
    explosion_damage = explosion_damage_value
    lifetime = life
    align_to_velocity = align
    speed = speed_value
    max_speed = speed_value
    if impact_stream_override:
        impact_stream = impact_stream_override
    var dir: = start_direction
    if dir == Vector2.ZERO:
        dir = Vector2.RIGHT
    velocity = dir.normalized() * speed_value
    if scale_mult != 1.0:
        scale = Vector2.ONE * scale_mult
    _set_frames(frames)
    if anim and anim.sprite_frames:
        anim.play("fly")
    if glow and glow.sprite_frames:
        glow.play("fly")
    if smoke:
        smoke.emitting = true
    if lifetime > 0.0 and not _timer_started:
        if is_inside_tree():
            _start_lifetime_timer()
        else:
            call_deferred("_start_lifetime_timer")

func _set_frames(frames: Array) -> void :
    if frames.is_empty():
        return
    if anim == null:
        return
    var sprite_frames: = SpriteFrames.new()
    sprite_frames.add_animation("fly")
    sprite_frames.set_animation_speed("fly", 10.0)
    for tex in frames:
        if tex:
            sprite_frames.add_frame("fly", tex)
    anim.sprite_frames = sprite_frames
    anim.animation = "fly"
    if glow:
        var glow_frames: = SpriteFrames.new()
        glow_frames.add_animation("fly")
        glow_frames.set_animation_speed("fly", 10.0)
        for tex in frames:
            if tex:
                glow_frames.add_frame("fly", tex)
        glow.sprite_frames = glow_frames
        glow.animation = "fly"

func _physics_process(delta: float) -> void :
    position += velocity * delta
    if align_to_velocity and velocity.length() > 0.01:
        rotation = velocity.angle()

func _start_lifetime_timer() -> void :
    if _timer_started:
        return
    if not is_inside_tree():
        call_deferred("_start_lifetime_timer")
        return
    var t: = Timer.new()
    t.wait_time = lifetime
    t.one_shot = true
    t.timeout.connect(_on_lifetime_timeout)
    add_child(t)
    t.start()
    _timer_started = true

func _on_lifetime_timeout() -> void :
    _explode()

func _apply_glow_material() -> void :
    if glow == null:
        return
    var mat: = CanvasItemMaterial.new()
    mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    glow.material = mat

func _spawn_impact_sfx() -> void :
    var stream: AudioStream = impact_stream
    if stream == null and impact_player:
        stream = impact_player.stream
    if stream == null:
        return
    var host: = get_parent()
    if host == null:
        return
    var sfx: = AudioStreamPlayer2D.new()
    sfx.stream = stream
    sfx.global_position = global_position
    host.add_child(sfx)
    sfx.play()
    if not sfx.finished.is_connected(Callable(sfx, "queue_free")):
        sfx.finished.connect(Callable(sfx, "queue_free"))

func _on_body_entered(body: Node) -> void :
    if body == null or _exploded:
        return
    if body.is_in_group("enemy"):
        return
    _explode()

func _on_area_entered(area: Area2D) -> void :
    if _exploded:
        return
    if area == null:
        return
    if area.is_in_group("enemy"):
        return
    _explode()

func _explode() -> void :
    if _exploded:
        return
    _exploded = true
    call_deferred("_finish_explode")

func _finish_explode() -> void :
    set_deferred("monitoring", false)
    set_deferred("collision_layer", 0)
    set_deferred("collision_mask", 0)
    if smoke:
        smoke.emitting = false
    _spawn_impact_sfx()
    var explosion: Node = ExplosionScene.instantiate()
    if explosion is Area2D:
        explosion.global_position = global_position
        explosion.set("damage", explosion_damage)
        if get_parent():
            get_parent().add_child(explosion)
    queue_free()
