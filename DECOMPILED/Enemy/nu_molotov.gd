extends Area2D





const FireScene: PackedScene = preload("res://Enemy/nu_fire.tscn")
const SFX_SMASH: AudioStream = preload("res://Audio/SoundEffect/glass-bottle-smash-277554.mp3")
const SFX_FIRE: AudioStream = preload("res://Audio/SoundEffect/fire-torch-whoosh-3-190299.mp3")

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D

var target_position: Vector2 = Vector2.ZERO
var damage: int = 12
var fire_duration: float = 5.0
var spin_speed: float = 12.0
var travel_time: float = 0.8
var _start_position: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _arc_height: float = 150.0

func _ready() -> void :
    _start_position = global_position
    set_collision_layer_value(1, false)
    set_collision_mask_value(1, true)

func setup(target: Vector2, dmg: int, fire_dur: float) -> void :
    target_position = target
    damage = dmg
    fire_duration = fire_dur
    _start_position = global_position

    var dist: float = _start_position.distance_to(target_position)
    _arc_height = max(dist * 0.4, 100.0)

func _physics_process(delta: float) -> void :
    _elapsed += delta
    var t: float = _elapsed / travel_time


    sprite.rotation += spin_speed * delta

    if t >= 1.0:

        _create_fire_zone()
        queue_free()
        return


    var linear_pos: Vector2 = _start_position.lerp(target_position, t)

    var arc_offset: float = 4.0 * _arc_height * t * (1.0 - t)
    global_position = Vector2(linear_pos.x, linear_pos.y - arc_offset)

func _create_fire_zone() -> void :

    _play_sound_at_position(SFX_SMASH, global_position)


    var spawn_root: Node = _get_spawn_root()
    var fire_pos: Vector2 = target_position
    var fire_dmg: int = damage
    var fire_dur: float = fire_duration


    var fire_spawner: = Node.new()
    fire_spawner.name = "FireSpawner"
    spawn_root.add_child(fire_spawner)


    var timer: = Timer.new()
    timer.wait_time = 0.15
    timer.one_shot = true
    fire_spawner.add_child(timer)


    timer.timeout.connect( func() -> void :

        var asp: = AudioStreamPlayer2D.new()
        asp.stream = SFX_FIRE
        asp.bus = "SFX"
        asp.volume_db = -3.0
        asp.max_distance = 2000.0
        spawn_root.add_child(asp)
        asp.global_position = fire_pos
        asp.play()
        asp.finished.connect(asp.queue_free)


        var fire_scene: PackedScene = load("res://Enemy/nu_fire.tscn")
        if fire_scene:
            var fire: Node = fire_scene.instantiate()
            if fire:
                spawn_root.add_child(fire)
                fire.global_position = fire_pos
                if fire.has_method("setup"):
                    fire.setup(fire_dmg, fire_dur)


        fire_spawner.queue_free()
    )
    timer.start()

func _spawn_fire_at(spawn_root: Node, fire_pos: Vector2, fire_dmg: int, fire_dur: float) -> void :

    _play_sound_at_position(SFX_FIRE, fire_pos)

    if FireScene:
        var fire: Node = FireScene.instantiate()
        if fire:
            spawn_root.add_child(fire)
            fire.global_position = fire_pos
            if fire.has_method("setup"):
                fire.setup(fire_dmg, fire_dur)

func _get_spawn_root() -> Node:
    if get_parent() != null:
        return get_parent()
    if get_tree() != null and get_tree().current_scene != null:
        return get_tree().current_scene
    return self

func _play_sound_at_position(stream: AudioStream, pos: Vector2) -> void :
    if stream == null:
        return
    var spawn_root: Node = _get_spawn_root()
    var asp: = AudioStreamPlayer2D.new()
    asp.stream = stream
    asp.bus = "SFX"
    asp.volume_db = -3.0
    asp.max_distance = 2000.0
    spawn_root.add_child(asp)
    asp.global_position = pos
    asp.play()
    asp.finished.connect(asp.queue_free)
