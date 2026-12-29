extends Area2D

@export var sprite_type: String = "head"
@export var level: int = 1
@export var damage: int = 5
@export var fall_speed: float = 200.0
@export var rotation_speed: float = 1.0
@export var bounce_speed: float = 100.0

var hits_remaining: int = 2
var velocity: Vector2 = Vector2.ZERO
var sprite_size_scale: float = 1.0
var viewport_rect: Rect2
var is_bouncing: bool = false
var enemies_in_range: Array = []
var bounce_count: int = 0
var max_bounces: int = 0
var hit_enemies: Array = []
var base_scales: Dictionary = {
    "head": Vector2(0.12, 0.18), 
    "arm": Vector2(0.11, 0.12), 
    "foot": Vector2(0.13, 0.19), 
    "torso": Vector2(0.14, 0.11), 
    "hand": Vector2(0.14, 0.15)
}
@export var glow_scale_per_part: Dictionary = {
    "head": 1.9, 
    "arm": 1.75, 
    "foot": 1.9, 
    "torso": 1.7, 
    "hand": 1.8
}
@export var glow_alpha_per_part: Dictionary = {
    "head": 0.78, 
    "arm": 0.7, 
    "foot": 0.78, 
    "torso": 0.68, 
    "hand": 0.74
}
@export var glow_color: Color = Color(0.6, 1.0, 0.7, 1.0)

@onready var head_sprite: Sprite2D = $HeadSprite
@onready var arm_sprite: Sprite2D = $ArmSprite
@onready var foot_sprite: Sprite2D = $FootSprite
@onready var torso_sprite: Sprite2D = $TorsoSprite
@onready var hand_sprite: Sprite2D = $HandSprite
@onready var glow_sprite: Sprite2D = $Glow
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
var glow_tween: Tween

func _ready() -> void :
    preload("res://Utility/base_fx.gd").attach(self, "corpse_rain")

    collision_layer = 3
    collision_mask = 2


    velocity = Vector2(0, fall_speed)


    var camera = get_tree().get_first_node_in_group("player_camera")
    if camera:
        viewport_rect = camera.get_viewport_rect()
        viewport_rect.position += camera.global_position - viewport_rect.size / 2
    else:
        viewport_rect = Rect2(Vector2.ZERO, get_viewport_rect().size)


    var sprite_nodes = {
        "head": head_sprite, 
        "arm": arm_sprite, 
        "foot": foot_sprite, 
        "torso": torso_sprite, 
        "hand": hand_sprite
    }
    if sprite_type in sprite_nodes and sprite_type in base_scales:
        for key in sprite_nodes:
            sprite_nodes[key].visible = (key == sprite_type)
            sprite_nodes[key].scale = base_scales[key]
        if not sprite_nodes[sprite_type].texture:
            push_error("No texture set for " + sprite_type + " sprite in CorpseRain")
        else:
            _update_glow(sprite_nodes[sprite_type])
    else:
        push_error("Invalid sprite_type: " + sprite_type + " in CorpseRain")
        sprite_type = "head"
        for key in sprite_nodes:
            sprite_nodes[key].visible = (key == "head")
            sprite_nodes[key].scale = base_scales["head"]


    update_stats()


    var player = get_tree().get_first_node_in_group("player")
    if player:
        max_bounces = int(floor((player.effect_duration_multiplier - 1.0) * 10))


    if not is_connected("body_entered", Callable(self, "_on_body_entered")):
        connect("body_entered", Callable(self, "_on_body_entered"))

func update_stats() -> void :

    match level:
        1:
            damage = 5
            sprite_size_scale = 1.0
        2:
            damage = 6
            sprite_size_scale = 1.1
        3:
            damage = 7
            sprite_size_scale = 1.2
        4:
            damage = 8
            sprite_size_scale = 1.3


    var player = get_tree().get_first_node_in_group("player")
    if player:
        damage = int(round(damage * player.damage_multiplier))
        sprite_size_scale *= (1.0 + player.spell_size)
        fall_speed *= player.projectile_speed_multiplier
        rotation_speed *= player.projectile_speed_multiplier


    var sprite_nodes = {
        "head": head_sprite, 
        "arm": arm_sprite, 
        "foot": foot_sprite, 
        "torso": torso_sprite, 
        "hand": hand_sprite
    }
    for key in sprite_nodes:
        if key in base_scales:
            sprite_nodes[key].scale = base_scales[key] * sprite_size_scale
            if key == sprite_type:
                _update_glow(sprite_nodes[key])


    var shape = collision_shape.shape as CircleShape2D
    if shape:
        shape.radius = 10.0 * sprite_size_scale
    else:
        push_error("CollisionShape2D has no CircleShape2D in CorpseRain")

    print("💀 [CORPSE DEBUG] Updated stats, type=", sprite_type, ", level=", level, ", damage=", damage, ", sprite_size_scale=", sprite_size_scale, ", sprite_scale=", sprite_nodes[sprite_type].scale)

func _physics_process(delta: float) -> void :

    if not is_bouncing:
        velocity.y += 400 * delta


    global_position += velocity * delta


    rotation += rotation_speed * delta


    var camera = get_tree().get_first_node_in_group("player_camera")
    var viewport_bottom = viewport_rect.position.y + viewport_rect.size.y
    if camera:
        viewport_bottom = camera.global_position.y + 360

    if global_position.y >= viewport_bottom:
        if bounce_count < max_bounces:
            bounce_count += 1
            velocity.y = - abs(velocity.y) * 0.6
            velocity.x = randf_range(-100, 100)
            is_bouncing = true
            hit_enemies.clear()
        else:
            queue_free()

func _update_glow(active_sprite: Sprite2D) -> void :
    if not glow_sprite or not active_sprite:
        return
    glow_sprite.position = active_sprite.position
    glow_sprite.scale = active_sprite.scale * _get_glow_scale()
    _start_glow_pulse()

func _start_glow_pulse() -> void :
    if not glow_sprite:
        return
    if glow_tween:
        glow_tween.kill()
    var base_alpha = _get_glow_alpha()
    var peak_alpha = clamp(base_alpha + 0.15, 0.0, 1.0)
    glow_sprite.modulate = Color(glow_color.r, glow_color.g, glow_color.b, base_alpha)
    glow_tween = create_tween().set_loops()
    glow_tween.tween_property(glow_sprite, "modulate", Color(glow_color.r + 0.15, glow_color.g, glow_color.b + 0.15, peak_alpha), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    glow_tween.tween_property(glow_sprite, "modulate", Color(glow_color.r, glow_color.g, glow_color.b, base_alpha), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _get_glow_scale() -> float:
    return float(glow_scale_per_part.get(sprite_type, 1.8))

func _get_glow_alpha() -> float:
    return float(glow_alpha_per_part.get(sprite_type, 0.75))

func _on_body_entered(body: Node) -> void :
    if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):

        if hit_enemies.find(body) != -1:
            return

        var angle = global_position.direction_to(body.global_position)
        body._on_hurt_box_hurt(damage, angle, 0)
        hit_enemies.append(body)


        if bounce_count < max_bounces:
            bounce_count += 1

            velocity = - angle * bounce_speed
            velocity.y = - abs(velocity.y)
            velocity.x += randf_range(-50, 50)
            is_bouncing = true
            hit_enemies.clear()
        else:
            hits_remaining -= 1
            if hits_remaining <= 0:
                queue_free()
