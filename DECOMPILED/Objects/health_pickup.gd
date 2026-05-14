
extends Area2D

@export var heal_amount: int = 10

var velocity: Vector2 = Vector2.ZERO
var fall_gravity: float = 300.0
var is_collected: bool = false
var target: Node = null
var magnet_speed: float = 200.0
var max_fall_y: float = INF

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var collect_sound: AudioStreamPlayer2D = $CollectSound

func _ready() -> void :
    add_to_group("pickup")
    add_to_group("loot")
    add_to_group("health")
    max_fall_y = global_position.y + 64.0
    if collect_sound:
        collect_sound.stream = preload("res://Audio/SoundEffect/mixkit-video-game-health-recharge-2837.wav")


    var cb_body = Callable(self, "_on_body_entered")
    var cb_area = Callable(self, "_on_area_entered")
    if not body_entered.is_connected(cb_body):
        body_entered.connect(cb_body)
    if not area_entered.is_connected(cb_area):
        area_entered.connect(cb_area)

func set_initial_velocity(vel: Vector2) -> void :
    velocity = vel

func _physics_process(delta: float) -> void :
    if is_collected:
        return

    if target:

        var direction: Vector2 = (target.global_position - global_position).normalized()
        position += direction * magnet_speed * delta
    else:

        if global_position.y >= max_fall_y:

            velocity = Vector2.ZERO
            global_position.y = max_fall_y
        else:
            velocity.y += fall_gravity * delta
            position += velocity * delta


        velocity.x *= 0.95

func _on_body_entered(body: Node) -> void :
    if is_collected:
        return

    if body.is_in_group("player"):
        collect()

func _on_area_entered(area: Node) -> void :
    if is_collected:
        return


    if area.name == "GrabArea":
        target = area.get_parent()


    if area.name == "CollectArea":
        collect()

func collect() -> int:
    if is_collected:
        return 0

    is_collected = true


    var player: Node = get_tree().get_first_node_in_group("player")
    if not player:
        queue_free()
        return 0


    var heal_value = heal_amount
    if "maxhp" in player:
        heal_value = max(heal_amount, int(player.maxhp * 0.25))
    if player.has_method("heal"):
        player.heal(heal_value)
    elif "hp" in player and "maxhp" in player:
        player.hp = min(player.hp + heal_value, player.maxhp)
        if player.has_node("HealthBar"):
            player.get_node("HealthBar").value = player.hp


    if collect_sound:
        collect_sound.play()
        collect_sound.finished.connect( func():
            if is_instance_valid(self):
                queue_free()
        )
        sprite.visible = false
        collision_shape.set_deferred("disabled", true)
    else:
        queue_free()
    return 0
