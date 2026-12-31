
extends StaticBody2D

@export var hp: int = 3
@export var drop_chances: Dictionary = {
    "freeze":     0.15,   # Screen-freeze pickup (was only in 4% special roll)
    "facemelt":   0.10,   # Wipe pickup
    "health":     0.25,
    "gold_small": 0.30,
    "gold_medium": 0.15,
    "gold_large":  0.05
}

var is_broken: bool = false

var health_pickup_scene: PackedScene   = preload("res://Objects/health_pickup.tscn")
var gold_small_scene: PackedScene      = preload("res://Objects/gold_small.tscn")
var gold_medium_scene: PackedScene     = preload("res://Objects/gold_medium.tscn")
var gold_large_scene: PackedScene      = preload("res://Objects/gold_large.tscn")
var special_pickup_scene: PackedScene  = preload("res://Objects/special_pickup.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hurt_box: Area2D = $HurtBox
@onready var break_particles: CPUParticles2D = $BreakParticles
@onready var break_sound: AudioStreamPlayer2D = $BreakSound

func _ready() -> void :
    add_to_group("container")


    if hurt_box:
        hurt_box.add_to_group("container_hurtbox")

        var cb = Callable(self, "_on_hurt_box_area_entered")
        if not hurt_box.area_entered.is_connected(cb):
            hurt_box.area_entered.connect(cb)


    if break_sound:
        var cb_sound = Callable(self, "_on_break_sound_finished")
        if not break_sound.finished.is_connected(cb_sound):
            break_sound.finished.connect(cb_sound)

func _on_hurt_box_area_entered(area: Area2D) -> void :

    if area.is_in_group("attack") or area.is_in_group("weapon_projectile"):
        take_damage(1)

func take_damage(amount: int) -> void :
    if is_broken:
        return

    hp -= amount


    _flash_damage()

    if hp <= 0:
        call_deferred("break_container")

func _flash_damage() -> void :
    if sprite:
        sprite.modulate = Color(1.5, 1.5, 1.5)
        get_tree().create_timer(0.1).timeout.connect( func():
            if is_instance_valid(sprite):
                sprite.modulate = Color.WHITE
        )

func break_container() -> void :
    if is_broken:
        return

    is_broken = true


    if break_particles:
        break_particles.emitting = true
    if break_sound:
        break_sound.play()


    if sprite:
        sprite.visible = false
    if collision_shape:
        collision_shape.set_deferred("disabled", true)
    if hurt_box:
        hurt_box.set_deferred("monitoring", false)


    _drop_loot()


    var timer = get_tree().create_timer(1.0)
    timer.timeout.connect( func():
        if is_instance_valid(self):
            queue_free()
    )

func _drop_loot() -> void :

    var roll = randf()
    var cumulative = 0.0
    var drop_type = ""

    for type in drop_chances:
        cumulative += drop_chances[type]
        if roll <= cumulative:
            drop_type = type
            break


    var pickup = null
    match drop_type:
        "health":
            pickup = health_pickup_scene.instantiate()
        "gold_small":
            pickup = gold_small_scene.instantiate()
        "gold_medium":
            pickup = gold_medium_scene.instantiate()
        "gold_large":
            pickup = gold_large_scene.instantiate()
        "freeze":
            # Spawn as a special pickup set to FREEZE kind
            pickup = special_pickup_scene.instantiate()
            pickup.pickup_kind = 0  # Kind.FREEZE
        "facemelt":
            # Spawn as a special pickup set to FACEMELT/Wipe kind
            pickup = special_pickup_scene.instantiate()
            pickup.pickup_kind = 1  # Kind.FACEMELT

    if pickup:
        var drop_position = global_position
        var initial_vel = Vector2(randf_range(-50, 50), -200)
        pickup.global_position = drop_position
        get_parent().add_child(pickup)
        if pickup.has_method("set_initial_velocity"):
            pickup.set_initial_velocity(initial_vel)

    # Additional special pickup roll (15% chance) — weighted heavily toward freeze & wipe
    var collector=get_tree().get_first_node_in_group("player")
    var fortune=collector.get_effective_luck() if collector and collector.has_method("get_effective_luck") else 0.0
    if randf() <= 0.15*(1.0+fortune):
        var sp = special_pickup_scene.instantiate()
        sp.global_position = global_position + Vector2(0, -8)
        # Weighted roll: FREEZE 45%, FACEMELT 35%, LUCK 12%, MAGNET 8%
        var sp_roll: float = randf()
        if sp_roll < 0.45:
            sp.pickup_kind = 0   # FREEZE
        elif sp_roll < 0.80:
            sp.pickup_kind = 1   # FACEMELT / Wipe
        elif sp_roll < 0.92:
            sp.pickup_kind = 2   # LUCK
        else:
            sp.pickup_kind = 3   # MAGNET
        get_parent().add_child(sp)

func _on_break_sound_finished() -> void :


    pass
