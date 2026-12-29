extends Area2D

const IceSpikesScene = preload("res://Player/Attack/ice_spikes.tscn")

signal remove_from_array(object: Node)

@export var level: int = 1
var spawn_extra: bool = true
var damage: int
var tick_speed: float
var zone_size: float
var knockback_amount: int = 0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_tick_timer: Timer = $DamageTickTimer
@onready var lifetime_timer: Timer = $LifetimeTimer
@onready var player = get_tree().get_first_node_in_group("player")
@onready var aura_sprite = $AuraSprite if has_node("AuraSprite") else null

var _aura_time: float = 0.0
var _aura_base_scale: Vector2 = Vector2(2, 2)
var _aura_active: bool = false

func _ready() -> void :
    if not preload("res://Utility/shot_budget.gd").admit(self, "ice_spikes"):
        return
    preload("res://Utility/base_fx.gd").attach(self, "ice_spikes")
    update_stats()


    if not aura_sprite:
        if has_node("AuraSprite"):
            aura_sprite = $AuraSprite
        else:
            aura_sprite = Sprite2D.new()
            aura_sprite.name = "AuraSprite"
            add_child(aura_sprite)
            aura_sprite.z_index = -2
            aura_sprite.centered = true


    var sc = preload("res://Textures/Items/Weapons/soft_circle.png")
    aura_sprite.texture = sc
    aura_sprite.modulate = Color(0.6, 0.851, 1.0, 0.745)
    var add_mat = CanvasItemMaterial.new()
    add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    aura_sprite.material = add_mat

    _aura_base_scale = Vector2(zone_size / 20.0, zone_size / 20.0)
    aura_sprite.scale = _aura_base_scale
    _aura_active = true

    if level == 1 and spawn_extra:
        spawn_extra = false
        var extra = IceSpikesScene.instantiate() as Area2D
        extra.level = level
        extra.spawn_extra = false
        get_parent().add_child(extra)
        extra.global_position = global_position

    var circle: = collision_shape.shape as CircleShape2D
    circle.radius = zone_size
    scale = Vector2(0.5, 0.5) * (zone_size / 30.0)
    damage_tick_timer.wait_time = tick_speed


    lifetime_timer.wait_time = 5.0 * player.effect_duration_multiplier

    if not damage_tick_timer.is_connected("timeout", Callable(self, "_on_damage_tick_timer_timeout")):
        damage_tick_timer.connect("timeout", Callable(self, "_on_damage_tick_timer_timeout"))
    if not lifetime_timer.is_connected("timeout", Callable(self, "_on_lifetime_timer_timeout")):
        lifetime_timer.connect("timeout", Callable(self, "_on_lifetime_timer_timeout"))

    damage_tick_timer.start()
    lifetime_timer.start()

func update_stats() -> void :

    var base_size: float
    match level:
        1:
            damage = 1
            tick_speed = 0.5
            base_size = 30.0
        2:
            damage = 3
            tick_speed = 0.5
            base_size = 35.0
        3:
            damage = 3
            tick_speed = 0.4
            base_size = 35.0
        _:
            damage = 4
            tick_speed = 0.4
            base_size = 40.0




    damage = int(round(damage * player.damage_multiplier))
    tick_speed /= player.projectile_speed_multiplier
    base_size *= (1 + player.spell_size)


    var char_lvl: int = player.experience_level
    var factor: float
    if char_lvl == 1:
        factor = 2.0
    elif char_lvl == 2:
        factor = 2.0 * pow(0.75, 1)
    elif char_lvl == 3:
        factor = 2.0 * pow(0.75, 2)
    else:
        factor = 1.0

    zone_size = base_size * factor

func _on_damage_tick_timer_timeout() -> void :
    for body in get_overlapping_bodies():
        if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
            var angle = global_position.direction_to(body.global_position)
            body._on_hurt_box_hurt(damage, angle, knockback_amount)

func _on_lifetime_timer_timeout() -> void :
    emit_signal("remove_from_array", self)
    queue_free()

func _process(delta: float) -> void :

    if _aura_active and aura_sprite and _aura_base_scale:
        _aura_time += delta
        var aura_scale = 1.0 + (0.12 * sin(_aura_time * TAU * 1.2))
        aura_sprite.scale = _aura_base_scale * aura_scale
        var base_a = 0.65
        aura_sprite.modulate.a = clamp(base_a * (0.8 + 0.3 * (0.5 + 0.5 * sin(_aura_time * TAU * 1.2))), 0.05, 1.0)
