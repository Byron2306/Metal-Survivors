extends Area2D


@export var level: int = 1
@export var damage: int = 2
@export var speed: float = 200.0
@export var pierce_count: int = 0
@export var textures: Array[Texture2D] = []
@export var camera_path: NodePath


var direction: Vector2 = Vector2.ZERO
var hits: int = 0
var cam: Camera2D = null
var viewport_size: Vector2 = Vector2.ZERO
var bounce_count: int = 0
var max_bounces: int = 0

var _base_speed: float = 0.0
var _base_scale: Vector2 = Vector2(0, 0)
var glow_tween: Tween
var glow_base_scale: Vector2 = Vector2(0, 0)


@onready var sprite: Sprite2D = $Sprite2D
@onready var initial_scale: Vector2 = sprite.scale
@onready var glow_sprite: Sprite2D = $Glow
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void :
    preload("res://Utility/base_fx.gd").attach(self, "razor_pick")

    set_physics_process(true)
    _base_speed = speed
    _base_scale = scale
    glow_base_scale = glow_sprite.scale if glow_sprite else Vector2.ONE
    _start_gold_pulse()


    if camera_path and has_node(camera_path):
        cam = get_node(camera_path) as Camera2D
    else:
        cam = get_viewport().get_camera_2d()

    viewport_size = get_viewport_rect().size


    var player = get_tree().get_first_node_in_group("player")
    if player:
        max_bounces = int(floor((player.effect_duration_multiplier - 1.0) * 10))
        scale = _base_scale * (1.0 + player.spell_size)


    var cb = Callable(self, "_on_body_entered")
    if not is_connected("body_entered", cb):
        connect("body_entered", cb)

func _start_gold_pulse() -> void :
    var target = glow_sprite if glow_sprite else sprite
    if not target:
        return
    if glow_tween:
        glow_tween.kill()
    target.modulate = Color(1, 0.85, 0.35, 0.9)
    glow_tween = create_tween().set_loops()
    glow_tween.tween_property(target, "modulate", Color(1, 1, 0.6, 0.9), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    glow_tween.tween_property(target, "modulate", Color(1, 0.85, 0.35, 0.9), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func initialize(dir: Vector2, pick_index: int = 0) -> void :

    direction = dir.normalized()
    hits = 0
    bounce_count = 0


    var player = get_tree().get_first_node_in_group("player")
    if player:
        damage = int(round(damage * player.damage_multiplier))
        speed = _base_speed * player.projectile_speed_multiplier


    sprite.rotation = direction.angle() - PI / 2


    if textures.size() > 0:
        var tex = textures[pick_index % textures.size()]
        sprite.texture = tex

        sprite.scale = initial_scale
        if glow_sprite:
            glow_sprite.scale = initial_scale * 7
            glow_sprite.position = sprite.position


    sprite.position = Vector2.ZERO
    collision_shape.position = Vector2.ZERO
    sprite.z_index = 1
    if glow_sprite:
        glow_sprite.position = Vector2.ZERO

func _physics_process(delta: float) -> void :

    position += direction * speed * delta


    if cam:
        var half = viewport_size * 0.5 * cam.zoom
        var center = cam.global_position
        var bounds = Rect2(center - half, half * 2)
        if not bounds.has_point(global_position):
            queue_free()

func _on_body_entered(body: Node) -> void :
    if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(damage, direction, 0)
        hits += 1


        if bounce_count < max_bounces:
            bounce_count += 1
            hits = 0
            var random_angle = randf_range(0, TAU)
            direction = Vector2(cos(random_angle), sin(random_angle))
            sprite.rotation = direction.angle() - PI / 2
        else:
            queue_free()
    elif body.is_in_group("wall"):
        queue_free()

func get_last_movement() -> Vector2:
    return direction
