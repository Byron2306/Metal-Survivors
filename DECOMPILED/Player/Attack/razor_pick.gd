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
const TINT := [Color("ff4837"),Color("2bd7ff"),Color("bcff24"),Color("c063ff")]


@onready var sprite: Sprite2D = $Sprite2D
@onready var initial_scale: Vector2 = sprite.scale
@onready var glow_sprite: Sprite2D = $Glow
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void :
    if not preload("res://Utility/shot_budget.gd").admit(self, "razor_pick"):
        return

    set_physics_process(true)
    _base_speed = speed
    _base_scale = scale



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
        # Keep the colour cycle going across short volleys, including rank one.
        if player:
            pick_index = int(player.get_meta("next_pick_style", pick_index))
            player.set_meta("next_pick_style", (pick_index + 1) % textures.size())
        var tex = textures[pick_index % textures.size()]
        sprite.texture = tex

        sprite.scale = initial_scale
        if glow_sprite:
            glow_sprite.modulate = Color(TINT[posmod(pick_index,4)],0.44)
            glow_sprite.scale = Vector2.ONE * (26.0 / maxf(1.0,glow_sprite.texture.get_width()))
            glow_sprite.position = sprite.position


    sprite.position = Vector2.ZERO
    collision_shape.position = Vector2.ZERO
    sprite.z_index = 1
    if glow_sprite:
        glow_sprite.position = Vector2.ZERO

func _physics_process(delta: float) -> void :

    position += direction * speed * delta


    if cam:
        var bounds := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
        if not bounds.has_point(global_position):
            queue_free()

func _on_body_entered(body: Node) -> void :
    if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,body,damage,"razor_pick",true), direction, 0, "Razor Picks")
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
