extends Area2D


signal remove_from_array(node)
signal beat_started(node)
signal beat_stopped()
signal expired()


@export var rune_name: String = "fehu"
@export var rune_effect: String = "poison"
@export var rune_aura_color: Color = Color(0.3, 1, 0.3, 0.6)
@export var tick_interval: float = 0.5
@export var lifetime: float = 3.0
@export var damage: int = 1
@export var slow_factor: float = 0.5

@export var beat_amp: float = 0.12
@export var beat_freq: float = 1.0
@export var aura_amp: float = 0.4
@export var aura_freq: float = 1.2
@export var aura_scale_multiplier: float = 2.0
@export var override_sprite_scale: Vector2 = Vector2(0.2, 0.2)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_timer: Timer = $DamageTickTimer
@onready var life_timer: Timer = $LifetimeTimer
@onready var sprite: Sprite2D = $Sprite2D
@onready var aura_sprite: Sprite2D = $AuraSprite if has_node("AuraSprite") else null

var _beat_time: float = 0.0
var _base_sprite_scale: Vector2
var _beat_active: bool = false
var _aura_time: float = 0.0
var _aura_base_scale: Vector2
var _aura_active: bool = false

func _ready() -> void :
    if not preload("res://Utility/shot_budget.gd").admit(self, "galdr_zone"):
        # The next rune is scheduled by the removal signal.
        emit_signal("remove_from_array", self)
        return
    preload("res://Utility/base_fx.gd").attach(self, "galdr_zone")
    damage_timer.wait_time = tick_interval
    damage_timer.one_shot = false
    life_timer.wait_time = lifetime
    life_timer.one_shot = true
    if not damage_timer.is_connected("timeout", Callable(self, "_on_damage_tick_timer_timeout")):
        damage_timer.connect("timeout", Callable(self, "_on_damage_tick_timer_timeout"))
    if not life_timer.is_connected("timeout", Callable(self, "_on_lifetime_timer_timeout")):
        life_timer.connect("timeout", Callable(self, "_on_lifetime_timer_timeout"))
    damage_timer.start()
    life_timer.start()


    var shape = collision_shape.shape
    if shape and shape is CircleShape2D:
        var base = 40.0
        var scale_factor = 1.0
        if base != 0:
            scale_factor = shape.radius / base

        if sprite:
            var sprite_scale_factor = max(0.2, scale_factor * 0.25)
            sprite.scale = Vector2(sprite_scale_factor, sprite_scale_factor)
            _base_sprite_scale = sprite.scale

            if override_sprite_scale != Vector2(0, 0):
                sprite.scale = override_sprite_scale
                _base_sprite_scale = sprite.scale

            _aura_base_scale = _base_sprite_scale * aura_scale_multiplier
        else:
            _aura_base_scale = Vector2(1.5, 1.5)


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

    aura_sprite.modulate = rune_aura_color

    var add_mat = CanvasItemMaterial.new()
    add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    aura_sprite.material = add_mat

    aura_sprite.scale = (_aura_base_scale * 2.0) if _aura_base_scale else Vector2(3, 3)
    _aura_active = true
    _beat_active = true
    emit_signal("beat_started", self)

func _process(delta: float) -> void :

    if _beat_active and sprite and _base_sprite_scale:
        _beat_time += delta
        var beat_scale = 1.0 + (beat_amp * sin(_beat_time * TAU * beat_freq))
        sprite.scale = _base_sprite_scale * beat_scale


    if _aura_active and aura_sprite and _aura_base_scale:
        _aura_time += delta
        var aura_scale = 1.0 + (aura_amp * sin(_aura_time * TAU * aura_freq))
        aura_sprite.scale = _aura_base_scale * aura_scale

        var base_a = rune_aura_color.a
        aura_sprite.modulate.a = clamp(base_a * (0.75 + 0.25 * (0.5 + 0.5 * sin(_aura_time * TAU * aura_freq))), 0.05, 1.0)



func _on_damage_tick_timer_timeout() -> void :
    for body in get_overlapping_bodies():
        if body.is_in_group("enemy") and body.has_method("_apply_status_effect"):
            match rune_effect:
                "poison":
                    body._apply_status_effect("poison", 5.0, {"tick_interval": tick_interval, "damage": damage})
                "slow":
                    body._apply_status_effect("slow", 5.0, {"slow_factor": slow_factor})
                "burn":
                    body._apply_status_effect("burn", 5.0, {"tick_interval": tick_interval, "damage": damage})

func _on_lifetime_timer_timeout() -> void :

    _beat_active = false
    _aura_active = false
    emit_signal("beat_stopped")
    emit_signal("remove_from_array", self)
    emit_signal("expired")
    queue_free()
