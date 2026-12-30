extends Node2D






const BulletScene: PackedScene = preload("res://Enemy/nu_bullet.tscn")
const SFX_CAR: AudioStream = preload("res://Audio/SoundEffect/car-driving-away-345709.mp3")
const SFX_GUNFIRE: AudioStream = preload("res://Audio/SoundEffect/066495_fully-automatic-pistol-uzi-39773.mp3")

@onready var sprite: Sprite2D = $Sprite2D
@onready var shoot_timer: Timer = $ShootTimer
@onready var sfx_car: AudioStreamPlayer2D = $SFXCar
@onready var sfx_gun: AudioStreamPlayer2D = $SFXGun

var speed: float = 400.0
var bullet_damage: int = 6
var travel_distance: float = 1200.0
var _traveled: float = 0.0
var _shoot_interval: float = 0.12
var _bullets_per_burst: int = 3
var _burst_count: int = 0

func _ready() -> void :
    shoot_timer.wait_time = _shoot_interval
    shoot_timer.timeout.connect(_on_shoot_timer_timeout)

    sfx_car.stream = SFX_CAR
    sfx_car.play()
    sfx_gun.stream = SFX_GUNFIRE
    sfx_gun.play()
    shoot_timer.start()

func setup(spd: float, dmg: int, travel_dist: float) -> void :
    speed = spd
    bullet_damage = dmg
    travel_distance = travel_dist

func _physics_process(delta: float) -> void :

    var move_amount: float = speed * delta
    position.x += move_amount
    _traveled += move_amount

    if _traveled >= travel_distance:
        _cleanup()

func _on_shoot_timer_timeout() -> void :
    _fire_bullet_burst()

func _fire_bullet_burst() -> void :
    if BulletScene == null:
        return


    for i in range(_bullets_per_burst):
        var bullet: Node = preload("res://Utility/crowd_limit.gd").launch(self,BulletScene)
        if bullet:
            var spawn_root: Node = _get_spawn_root()
            spawn_root.add_child(bullet)

            var offset_x: float = randf_range(-20, 20)
            bullet.global_position = global_position + Vector2(offset_x, 20)

            var spread: float = randf_range(-0.2, 0.2)
            var dir: Vector2 = Vector2(spread, 1.0).normalized()
            if bullet.has_method("setup"):
                bullet.setup(dir, 500.0, bullet_damage)

func _get_spawn_root() -> Node:
    if get_parent() != null:
        return get_parent()
    if get_tree() != null and get_tree().current_scene != null:
        return get_tree().current_scene
    return self

func _cleanup() -> void :
    sfx_car.stop()
    sfx_gun.stop()
    queue_free()

func _exit_tree() -> void :
    if sfx_car and sfx_car.playing:
        sfx_car.stop()
    if sfx_gun and sfx_gun.playing:
        sfx_gun.stop()
