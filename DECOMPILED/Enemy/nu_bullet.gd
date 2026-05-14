extends Area2D





@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D

var direction: Vector2 = Vector2.DOWN
var speed: float = 500.0
var damage: int = 6
var _lifetime: float = 5.0

func _ready() -> void :
    body_entered.connect(_on_body_entered)
    set_collision_layer_value(1, false)
    set_collision_mask_value(1, true)

func setup(dir: Vector2, spd: float, dmg: int) -> void :
    direction = dir.normalized()
    speed = spd
    damage = dmg

    rotation = direction.angle() + PI / 2.0

func _physics_process(delta: float) -> void :
    position += direction * speed * delta
    _lifetime -= delta
    if _lifetime <= 0:
        queue_free()

func _on_body_entered(body: Node2D) -> void :
    if body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(damage, 0.0, Vector2.ZERO)
    queue_free()
