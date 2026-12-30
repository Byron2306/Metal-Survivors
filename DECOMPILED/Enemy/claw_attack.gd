extends Area2D







const CLAW_FRAMES: = [
    preload("res://Textures/Classic_01.png"), 
    preload("res://Textures/Classic_02.png"), 
    preload("res://Textures/Classic_03.png"), 
    preload("res://Textures/Classic_04.png"), 
    preload("res://Textures/Classic_05.png"), 
    preload("res://Textures/Classic_06.png")
]

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var anim_timer: Timer = $AnimTimer

var damage: int = 15
var direction: Vector2 = Vector2.RIGHT
var _current_frame: int = 0
var _has_hit: bool = false

func _ready() -> void :
    collision_layer = 0
    collision_mask = 1

    body_entered.connect(_on_body_entered)

    anim_timer.wait_time = 0.08
    anim_timer.timeout.connect(_on_anim_timer_timeout)
    anim_timer.start()


    if sprite and CLAW_FRAMES.size() > 0:
        sprite.texture = CLAW_FRAMES[0]

func setup(dmg: int, dir: Vector2) -> void :
    damage = dmg
    direction = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT


    rotation = direction.angle()

func _on_anim_timer_timeout() -> void :
    _current_frame += 1

    if _current_frame >= CLAW_FRAMES.size():

        queue_free()
        return

    if sprite:
        sprite.texture = CLAW_FRAMES[_current_frame]

func _on_body_entered(body: Node2D) -> void :
    if _has_hit:
        return

    if body.is_in_group("player") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(damage, 0.0, 0.0)
        _has_hit = true
