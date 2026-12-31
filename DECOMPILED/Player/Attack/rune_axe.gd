extends Area2D
class_name RuneAxeSlice

@export var damage: int = 3
@export var swing_time: float = 0.6

enum SwingDir{LEFT, RIGHT}

@onready var sprite: Sprite2D = $Sprite2D
@onready var col_shape: CollisionShape2D = $CollisionShape2D

var _base_scale: Vector2 = Vector2.ONE



const AXE_SPAWN_OFFSET: = Vector2(0, -40)

func _ready() -> void :
    preload("res://Utility/base_fx.gd").attach(self, "rune_axe")
    _base_scale = scale

    monitoring = true

    col_shape.disabled = false

    connect("body_entered", Callable(self, "_on_body_entered"))

func start_swing(dir: int) -> void :
    position = AXE_SPAWN_OFFSET


    var player = get_tree().get_first_node_in_group("player")
    if player:
        damage = int(round(damage * player.damage_multiplier))
        scale = _base_scale * (1.0 + player.spell_size)
        swing_time /= player.projectile_speed_multiplier

    var target_angle = PI / 2 if dir == SwingDir.RIGHT else - PI / 2

    var tw = create_tween()
    tw.tween_method(
        Callable(self, "orbit_to_angle"), 
        0.0, 
        target_angle, 
        swing_time
    )
    tw.tween_callback(Callable(self, "queue_free"))
    tw.play()


func orbit_to_angle(a: float) -> void :

    position = AXE_SPAWN_OFFSET.rotated(a)

    rotation = a

func _on_body_entered(body: Node) -> void :
    if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
        var dir_vec = (position - AXE_SPAWN_OFFSET).normalized()
        body._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,body,damage,"rune_axe",true), dir_vec, 0)
    elif body.is_in_group("wall"):
        queue_free()
