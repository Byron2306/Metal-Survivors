
extends Area2D

@export var level: int = 1
@export var base_damage: int = 5
@export var base_radius: float = 35.0
@export var base_tick_rate: float = 0.1

var damage: int
var damage_radius: float
var tick_rate: float

var player
var has_exploded: bool = false
var spawned_at_msec: int = 0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_timer: Timer = $DamageTimer
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var glow_purple: Sprite2D = $GlowPurple
@onready var glow_explosion: Sprite2D = $GlowExplosion

func _ready() -> void :
    if not preload("res://Utility/shot_budget.gd").admit(self, "bomb_banger"):
        return
    preload("res://Utility/base_fx.gd").attach(self, "bomb_banger")
    spawned_at_msec = Time.get_ticks_msec()
    add_to_group("bomb_banger")


    var players = get_tree().get_nodes_in_group("player")
    if players.is_empty():
        push_error("BombBanger: no Player in group 'player'")
        return
    player = players[0]


    match level:
        1:
            base_damage = 5
            base_radius = 35.0
        2:
            base_damage = 7
            base_radius = 40.0
        3:
            base_damage = 9
            base_radius = 50.0
        4:
            base_damage = 12
            base_radius = 60.0


    damage = int(round(base_damage * player.damage_multiplier))
    damage_radius = base_radius * (1.0 + player.spell_size)
    tick_rate = base_tick_rate / player.projectile_speed_multiplier


    var circle = collision_shape.shape as CircleShape2D
    circle.radius = 35.0  # Keep the contact trigger independent of blast size.


    animated_sprite.scale = Vector2.ONE


    damage_timer.wait_time = tick_rate
    damage_timer.one_shot = false
    damage_timer.autostart = false


    animated_sprite.play("banger")
    if glow_purple:
        glow_purple.visible = true
    if glow_explosion:
        glow_explosion.visible = false


    connect("body_entered", Callable(self, "_on_body_entered"))
    animated_sprite.connect("animation_finished", Callable(self, "_on_animation_finished"))
    damage_timer.connect("timeout", Callable(self, "_on_DamageTimer_timeout"))

func _on_body_entered(body: Node) -> void :
    if has_exploded:
        return
    if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
        _trigger_explosion()

func _trigger_explosion() -> void :
    if has_exploded: return
    has_exploded = true
    collision_shape.shape.set_deferred("radius",damage_radius)

    # Keep the original thirteen ticks at 12 fps, with the fire centred on the hit area.
    var reach := damage_radius * absf(collision_shape.scale.x)
    animated_sprite.scale = Vector2.ONE * (reach * 3.0 / 128.0)
    animated_sprite.play("bomb")
    animated_sprite.frame = 0
    if glow_purple:
        glow_purple.visible = false
    if glow_explosion:
        glow_explosion.visible = true
        glow_explosion.scale = Vector2.ONE * (reach * 3.6 / maxf(1.0,glow_explosion.texture.get_width()))
        create_tween().tween_property(glow_explosion,"modulate:a",0.0,0.55)

    audio_player.play()

    damage_timer.start()

func force_explode() -> void :
    if has_exploded:
        return
    _trigger_explosion()

func _on_DamageTimer_timeout() -> void :
    var initial_strike=soul_first
    soul_first=false

    for body in get_overlapping_bodies():
        if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
            var dir = (body.global_position - global_position).normalized()
            body._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,body,damage,"bomb_banger",initial_strike), dir, 0, "Bomb Banger")

func _on_animation_finished() -> void :

    damage_timer.stop()
    queue_free()

var soul_first=true
