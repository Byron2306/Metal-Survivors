extends Area2D


@export var level: int = 1
@export var hp: int = 9999
@export var speed: float = 100.0
@export var damage: int = 2
@export var attack_size: float = 1.0
@export var knockback_amount: int = 100

@export var max_time_alive: float = 5.0
@export var homing_radius: float = 300.0
@export var camera_path: NodePath


var last_movement: Vector2 = Vector2.ZERO
var angle: Vector2 = Vector2.ZERO
var angle_less: Vector2 = Vector2.ZERO
var angle_more: Vector2 = Vector2.ZERO
var target_enemy: Node2D
var retarget_in := 0.0
var _age: float = 0.0
var cam: Camera2D = null

@onready var player = get_tree().get_first_node_in_group("player")

func _ready() -> void :
    if not preload("res://Utility/shot_budget.gd").admit(self, "tornado"):
        return
    preload("res://Utility/base_fx.gd").attach(self, "tornado")

    add_to_group("enemy_tornado")


    if camera_path and has_node(camera_path):
        cam = get_node(camera_path) as Camera2D
    else:
        cam = get_viewport().get_camera_2d()


    if player:
        level = player.tornado_level
        var p_speed = player.movement_speed
        speed = max(speed, p_speed * 1.5)


    match level:
        1:
            damage = 2
        2:
            damage = 3
        3:
            damage = 4
        4:
            damage = 5
        _:
            damage = 2


    if player:
        damage = int(round(damage * player.damage_multiplier))
        attack_size *= (1.0 + player.spell_size)
        max_time_alive *= player.effect_duration_multiplier
    else:

        damage = int(round(damage * 1.0))
        attack_size *= 1.0
        max_time_alive *= 1.0


    if level == 4:
        knockback_amount = int(knockback_amount * 1.25)


    collision_layer = 0
    collision_mask = 2
    if not is_connected("body_entered", Callable(self, "_on_body_entered")):
        connect("body_entered", Callable(self, "_on_body_entered"))


    _compute_angles()


    _start_tweens()

func _compute_angles() -> void :
    var move_to_less: Vector2
    var move_to_more: Vector2
    match last_movement:
        Vector2.UP, Vector2.DOWN:
            move_to_less = global_position + Vector2(randf_range(-1, -0.25), last_movement.y) * 500
            move_to_more = global_position + Vector2(randf_range(0.25, 1), last_movement.y) * 500
        Vector2.LEFT, Vector2.RIGHT:
            move_to_less = global_position + Vector2(last_movement.x, randf_range(-1, -0.25)) * 500
            move_to_more = global_position + Vector2(last_movement.x, randf_range(0.25, 1)) * 500
        _:
            move_to_less = global_position + Vector2(last_movement.x, last_movement.y * randf_range(0, 0.75)) * 500
            move_to_more = global_position + Vector2(last_movement.x * randf_range(0, 0.75), last_movement.y) * 500

    angle_less = (move_to_less - global_position).normalized()
    angle_more = (move_to_more - global_position).normalized()

    if randf() < 0.5:
        angle = angle_less
    else:
        angle = angle_more

func _start_tweens() -> void :
    var initial_tween = create_tween().set_parallel(true)
    initial_tween.tween_property(self, "scale", Vector2.ONE * attack_size, 3.0).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
    var final_speed = speed
    speed /= 5.0
    initial_tween.tween_property(self, "speed", final_speed, 6.0).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
    initial_tween.play()

    var zig_tween = create_tween()
    var flips = 6
    for i in range(flips):
        var target: Vector2
        if i % 2 == 0:
            target = angle_more
        else:
            target = angle_less
        zig_tween.tween_property(self, "angle", target, 2.0)
    zig_tween.play()

func _physics_process(delta: float) -> void :

    _age += delta
    if _age > max_time_alive:
        queue_free()
        return


    if cam:
        var bounds := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect().grow(100.0)
        if not bounds.has_point(global_position):
            queue_free()
            return


    if level >= 3:
        retarget_in -= delta
        if retarget_in <= 0.0:
            retarget_in = 0.15
            target_enemy = null
            var best_sq := homing_radius * homing_radius
            for e in get_tree().get_nodes_in_group("enemy"):
                var d := global_position.distance_squared_to(e.global_position)
                if d < best_sq:
                    best_sq = d
                    target_enemy = e
        if is_instance_valid(target_enemy):
            angle = angle.lerp(global_position.direction_to(target_enemy.global_position), 0.1)

    position += angle * speed * delta

func _on_body_entered(body: Node) -> void :
    if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
        body._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,body,damage,"tornado",soul_first), angle, knockback_amount)
        soul_first=false

func _on_timer_timeout() -> void :
    queue_free()

var soul_first=true
