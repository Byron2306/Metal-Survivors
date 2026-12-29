extends Area2D


const IceSpearScene: PackedScene = preload("res://Player/Attack/ice_spear.tscn")

var spawn_extras: bool = true
var level: int = 1
var hp: int = 1
var speed: float = 100.0
var damage: int = 5
var knockback_amount: int = 100
var attack_size: float = 1.0

var move_direction: Vector2 = Vector2.ZERO
var bounce_count: int = 0
var max_bounces: int = 0

@onready var player = get_tree().get_first_node_in_group("player")
@onready var sprite: AnimatedSprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var despawn_timer: Timer = $Timer
@onready var aura_sprite = $AuraSprite if has_node("AuraSprite") else null

var _aura_time: float = 0.0
var _aura_base_scale: Vector2 = Vector2(-1, -1)
var _aura_active: bool = false
const AURA_BASE_ALPHA: = 0.35
const AURA_PULSE_MULT: = 0.25
const AURA_PULSE_SPEED: = 1.0

func _ready() -> void :
    if not preload("res://Utility/shot_budget.gd").admit(self, "ice_spear"):
        return
    preload("res://Utility/base_fx.gd").attach(self, "ice_spear")
    _set_stats()
    sprite.scale = Vector2.ONE * attack_size
    _animate_size()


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
    aura_sprite.modulate = Color(1.0, 0.95, 0.2, AURA_BASE_ALPHA)
    var add_mat = CanvasItemMaterial.new()
    add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    aura_sprite.material = add_mat


    _aura_base_scale = Vector2(1.1 * attack_size, 0.7 * attack_size)
    aura_sprite.scale = _aura_base_scale

    aura_sprite.rotation = rotation
    _aura_active = true


    if player:
        max_bounces = int(floor((player.effect_duration_multiplier - 1.0) * 10))


    var body_c = Callable(self, "_on_body_entered")
    if not is_connected("body_entered", body_c):
        connect("body_entered", body_c)
    var timer_c = Callable(self, "_on_timer_timeout")
    if not despawn_timer.is_connected("timeout", timer_c):
        despawn_timer.connect("timeout", timer_c)

    # The parent assigns every extra spear its target in the same volley.
    if not spawn_extras:
        despawn_timer.start()
        return
    var enemies: Array = get_tree().get_nodes_in_group("enemy")


    if level > 1 and spawn_extras:
        spawn_extras = false
        var spears: Array = [self]
        var extras := level - 1
        if player and "shot_budget" in player:
            extras = mini(extras, player.shot_budget.available("ice_spear"))
        for i in range(extras):
            var extra = IceSpearScene.instantiate() as Area2D
            extra.level = level
            extra.spawn_extras = false
            get_parent().add_child(extra)
            spears.append(extra)

        var avail = enemies.duplicate()
        for spear in spears:
            spear.global_position = global_position
            var dir: Vector2
            if avail.size() > 0:
                var best_idx: int = 0
                var best_dist: float = avail[0].global_position.distance_to(global_position)
                for j in range(1, avail.size()):
                    var d: float = avail[j].global_position.distance_to(global_position)
                    if d < best_dist:
                        best_dist = d
                        best_idx = j
                dir = (avail[best_idx].global_position - global_position).normalized()
                avail.remove_at(best_idx)
            else:
                var a = randf_range(0, TAU)
                dir = Vector2(cos(a), sin(a))
            spear.move_direction = dir
            spear.rotation = dir.angle() + deg_to_rad(135)
        return


    if enemies.size() > 0:
        var best = enemies[0]
        var bestd: float = best.global_position.distance_to(global_position)
        for e in enemies:
            var d: float = e.global_position.distance_to(global_position)
            if d < bestd:
                bestd = d
                best = e
        move_direction = (best.global_position - global_position).normalized()
    else:
        var a = randf_range(0, TAU)
        move_direction = Vector2(cos(a), sin(a))

    rotation = move_direction.angle() + deg_to_rad(135)
    despawn_timer.start()

func _physics_process(delta: float) -> void :
    global_position += move_direction * speed * delta


    if _aura_active and aura_sprite and _aura_base_scale:
        _aura_time += delta
        var pulse_amp = AURA_PULSE_MULT
        var aura_scale = 1.0 + (pulse_amp * sin(_aura_time * TAU * AURA_PULSE_SPEED))
        aura_sprite.scale = _aura_base_scale * aura_scale

        aura_sprite.modulate.a = clamp(AURA_BASE_ALPHA * (0.7 + 0.3 * (0.5 + 0.5 * sin(_aura_time * TAU * AURA_PULSE_SPEED))), 0.05, 0.6)

func _on_body_entered(body: Node) -> void :
    if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
        var ang = global_position.direction_to(body.global_position)
        body._on_hurt_box_hurt(damage, ang, knockback_amount)

        if level < 4:

            if bounce_count < max_bounces:
                bounce_count += 1

                var random_angle = randf_range(0, TAU)
                move_direction = Vector2(cos(random_angle), sin(random_angle))
                rotation = move_direction.angle() + deg_to_rad(135)
                collision_shape.set_deferred("disabled", false)
            else:
                collision_shape.set_deferred("disabled", true)
                queue_free()
        else:

            hp -= 1
            if hp <= 0:

                if bounce_count < max_bounces:
                    bounce_count += 1
                    hp = 2
                    var random_angle = randf_range(0, TAU)
                    move_direction = Vector2(cos(random_angle), sin(random_angle))
                    rotation = move_direction.angle() + deg_to_rad(135)
                else:
                    collision_shape.set_deferred("disabled", true)
                    queue_free()

func _on_timer_timeout() -> void :
    queue_free()

func _set_stats() -> void :

    if level == 1:
        damage = 2
    elif level == 2:
        damage = 3
    elif level == 3:
        damage = 4
    else:
        damage = 5


    if level >= 4:
        hp = 2
    else:
        hp = 1

    knockback_amount = 100
    speed = 100.0
    attack_size = 1.0


    if player:
        damage = int(round(damage * player.damage_multiplier))
        speed *= player.projectile_speed_multiplier
        attack_size *= (1.0 + player.spell_size)

func _animate_size() -> void :
    var tw = create_tween()
    tw.tween_property(self, "scale", Vector2.ONE * attack_size, 1.0).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
    tw.play()
