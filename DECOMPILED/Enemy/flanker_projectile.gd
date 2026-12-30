




extends Area2D

@export var speed: float = 180.0
@export var damage: int = 5
@export var lifetime: float = 4.0

var velocity: Vector2 = Vector2.ZERO
var _timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void :
    sprite.texture = preload("res://Objects/soul_art.gd").fetch(4)
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    # Pin the skull to the collision centre. The tail is cosmetic.
    sprite.offset = Vector2(-70, 1)
    sprite.scale = Vector2.ONE * 0.18
    add_to_group("enemy_projectile")
    connect("body_entered", Callable(self, "_on_body_entered"))
    connect("area_entered", Callable(self, "_on_area_entered"))

func setup(direction: Vector2, proj_speed: float = 180.0, proj_damage: int = 5) -> void :
    velocity = direction.normalized() * proj_speed
    speed = proj_speed
    damage = proj_damage

    rotation = direction.angle()

func _physics_process(delta: float) -> void :
    _timer += delta
    if _timer > lifetime:
        queue_free()
        return

    global_position += velocity * delta

func _on_body_entered(body: Node2D) -> void :
    if body.is_in_group("player"):

        if body.has_method("_on_hurt_box_hurt"):
            body._on_hurt_box_hurt(damage, velocity.normalized(), 50.0)
        queue_free()

func _on_area_entered(area: Area2D) -> void :

    if area.get_parent() and area.get_parent().is_in_group("player"):
        var player_node = area.get_parent()
        if player_node.has_method("_on_hurt_box_hurt"):
            player_node._on_hurt_box_hurt(damage, velocity.normalized(), 50.0)
        queue_free()
