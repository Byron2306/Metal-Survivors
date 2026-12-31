extends Area2D

@export var level: int = 1
@export var damage: int = 2
@export var speed: float = 150.0
@export var pierce_count: int = 0
@export var camera_path: NodePath

var hits: int = 0
var direction: Vector2 = Vector2.ZERO
var cam: Camera2D = null
var viewport_size: Vector2 = Vector2.ZERO
var bounce_count: int = 0
var max_bounces: int = 0
var _base_scale: Vector2 = Vector2.ONE
@onready var aura_sprite = $AuraSprite if has_node("AuraSprite") else null
var _aura_time: float = 0.0
var _aura_base_scale: Vector2 = Vector2.ONE
var _aura_active: bool = false

func _ready() -> void :
    if not preload("res://Utility/shot_budget.gd").admit(self, "bass"):
        return
    preload("res://Utility/base_fx.gd").attach(self, "bass")
    set_physics_process(true)
    _base_scale = scale
    if camera_path and has_node(camera_path):
        cam = get_node(camera_path) as Camera2D
    else:
        cam = get_viewport().get_camera_2d()
    viewport_size = get_viewport().get_visible_rect().size if get_viewport() else get_viewport_rect().size


    var player = get_tree().get_first_node_in_group("player")
    if player:
        damage = int(round(damage * player.damage_multiplier))
        speed *= player.projectile_speed_multiplier
        max_bounces = int(floor((player.effect_duration_multiplier - 1.0) * 10))
        scale = _base_scale * (1.0 + player.spell_size)


    if not aura_sprite:
        if has_node("AuraSprite"):
            aura_sprite = $AuraSprite
        else:
            aura_sprite = Sprite2D.new()
            aura_sprite.name = "AuraSprite"
            add_child(aura_sprite)
            aura_sprite.z_index = -1
            aura_sprite.centered = true

    var sc = preload("res://Textures/Items/Weapons/soft_circle.png")
    aura_sprite.texture = sc
    aura_sprite.modulate = Color(0.946, 0.946, 0.946, 0.569)
    var add_mat = CanvasItemMaterial.new()
    add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    aura_sprite.material = add_mat

    _aura_base_scale = Vector2(0.3, 0.3) * (scale.x + scale.y) * 0.4
    aura_sprite.scale = _aura_base_scale
    _aura_active = true

    var cb = Callable(self, "_on_body_entered")
    if not is_connected("body_entered", cb):
        connect("body_entered", cb)
    direction = Vector2(-1, -1).normalized()
    rotation = direction.angle()

func _physics_process(delta: float) -> void :
    position += direction * speed * delta


    if _aura_active and aura_sprite and _aura_base_scale:
        _aura_time += delta
        var aura_scale = 1.0 + (0.18 * sin(_aura_time * TAU * 1.0))
        aura_sprite.scale = _aura_base_scale * aura_scale

        aura_sprite.modulate.a = clamp(0.6 * (0.8 + 0.4 * (0.5 + 0.5 * sin(_aura_time * TAU * 1.0))), 0.05, 1.0)
    if cam:
        var bounds := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
        if not bounds.has_point(global_position):
            queue_free()

func _on_body_entered(body: Node) -> void :
    if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,body,damage,"bass",false), Vector2(-1, -1).normalized(), 0, "bass")
        hits += 1

        if hits > pierce_count:
            if bounce_count < max_bounces:
                bounce_count += 1
                hits = 0
                var random_angle = randf_range(0, TAU)
                direction = Vector2(cos(random_angle), sin(random_angle))
                rotation = direction.angle()
            else:
                queue_free()
    elif body.is_in_group("wall"):
        queue_free()
