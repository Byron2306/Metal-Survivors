extends Node2D


var level: int = 1
var damage: int
var knockback_amount: int
var rotation_speed: float
var orbit_radius: float


var angle: float = 0.0

@onready var player = get_tree().get_first_node_in_group("player")
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void :
    preload("res://Utility/base_fx.gd").attach(self, "metal_spike")

    level = player.metalSpike_level


    match level:
        1:
            damage = 4;rotation_speed = 1.0;orbit_radius = 100.0
        2:
            damage = 5;rotation_speed = 1.2;orbit_radius = 100.0
        3:
            damage = 6;rotation_speed = 1.5;orbit_radius = 100.0
        4:
            damage = 8;rotation_speed = 2.0;orbit_radius = 120.0
        _:
            damage = 4;rotation_speed = 1.0;orbit_radius = 100.0


    damage = int(round(damage * player.damage_multiplier))
    rotation_speed *= player.projectile_speed_multiplier
    orbit_radius *= (1.0 + player.spell_size)

    knockback_amount = 100


    var cb = Callable(self, "_on_body_entered")
    if not is_connected("body_entered", cb):
        connect("body_entered", cb)

func _physics_process(delta: float) -> void :

    angle += rotation_speed * delta
    var offset = Vector2(cos(angle), sin(angle)) * orbit_radius
    global_position = player.global_position + offset
    rotation = angle + PI * 0.5

func _on_body_entered(body: Node) -> void :

    if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
        var dir = (body.global_position - global_position).normalized()
        body._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,body,damage,"metal_spike",false), dir, knockback_amount)
