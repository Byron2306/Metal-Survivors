extends "res://Enemy/enemy.gd"








const ProjectileScene: PackedScene = preload("res://Enemy/nu_projectile.tscn")
const MolotovScene: PackedScene = preload("res://Enemy/nu_molotov.tscn")
const CarScene: PackedScene = preload("res://Enemy/nu_car.tscn")

const SFX_INTRO: AudioStream = preload("res://Audio/SoundEffect/ElevenLabs_2026-01-17T10_01_12_Hip hop_gen_sp100_s50_sb75_v3.mp3")
const SFX_BLING: AudioStream = preload("res://Audio/SoundEffect/cashier-quotka-chingquot-sound-effect-129698.mp3")

@export var attack_interval: float = 4.0
@export var between_phase_gap: float = 0.5


@export var phase1_projectile_count: int = 3
@export var phase1_projectile_gap: float = 0.45
@export var phase1_damage: int = 8
@export var phase1_speed: float = 320.0


@export var phase2_molotov_count: int = 3
@export var phase2_molotov_gap: float = 0.3
@export var phase2_damage: int = 12
@export var phase2_fire_duration: float = 5.0


@export var phase3_car_speed: float = 400.0
@export var phase3_bullet_damage: int = 6

var _max_hp: float = 1.0
var _phase: int = 1
var _phase2_entered: bool = false
var _phase3_entered: bool = false
var _attack_running: bool = false
var _sfx_players: Dictionary = {}
var _attack_timer: Timer

func _ready() -> void :
    super._ready()
    _max_hp = max(float(hp), 1.0)
    _phase = 1
    _play_sfx("intro", SFX_INTRO)
    process_mode = Node.PROCESS_MODE_PAUSABLE
    _setup_attack_timer()

func _physics_process(delta: float) -> void :
    super._physics_process(delta)
    _check_phase_progress()

func _setup_attack_timer() -> void :
    _attack_timer = Timer.new()
    _attack_timer.name = "AttackTimer"
    _attack_timer.wait_time = max(attack_interval, 0.05)
    _attack_timer.one_shot = true
    _attack_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
    add_child(_attack_timer)
    _attack_timer.timeout.connect(_on_attack_timer_timeout)
    _attack_timer.start()

func _on_attack_timer_timeout() -> void :
    if _attack_running or get_tree().paused:
        _attack_timer.start()
        return
    _attack_running = true
    await _run_attack_sequence()
    _attack_running = false
    _attack_timer.start()

func _check_phase_progress() -> void :
    if not _phase2_entered and hp <= _max_hp * 0.66:
        _phase2_entered = true
        _phase = 2
        movement_speed *= 1.08
    if not _phase3_entered and hp <= _max_hp * 0.33:
        _phase3_entered = true
        _phase = 3
        movement_speed *= 1.12

func _run_attack_sequence() -> void :

    await _attack_bling_volley()

    if _phase >= 2:
        await get_tree().create_timer(max(between_phase_gap, 0.0)).timeout
        await _attack_molotov()

    if _phase >= 3:
        await get_tree().create_timer(max(between_phase_gap, 0.0)).timeout
        await _attack_driveby()

func _get_spawn_root() -> Node:
    if get_parent() != null:
        return get_parent()
    if get_tree() != null and get_tree().current_scene != null:
        return get_tree().current_scene
    return self




func _attack_bling_volley() -> void :
    if ProjectileScene == null:
        return
    var p: = player as Node2D
    if p == null:
        return

    for i in range(phase1_projectile_count):
        _play_sfx("bling", SFX_BLING)
        _spawn_bling_projectile(p.global_position)
        if i < phase1_projectile_count - 1:
            await get_tree().create_timer(max(phase1_projectile_gap, 0.05)).timeout

func _spawn_bling_projectile(target_pos: Vector2) -> void :
    var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,ProjectileScene)
    if proj:
        _get_spawn_root().add_child(proj)
        proj.global_position = global_position
        var dir: Vector2 = (target_pos - global_position).normalized()
        if proj.has_method("setup"):
            proj.setup(dir, phase1_speed, phase1_damage)




func _attack_molotov() -> void :
    if MolotovScene == null:
        return
    var p: = player as Node2D
    if p == null:
        return

    for i in range(phase2_molotov_count):
        _spawn_molotov(p.global_position)
        if i < phase2_molotov_count - 1:
            await get_tree().create_timer(max(phase2_molotov_gap, 0.05)).timeout

func _spawn_molotov(target_pos: Vector2) -> void :
    var molotov: Node = preload("res://Utility/crowd_limit.gd").launch(self,MolotovScene)
    if molotov:
        _get_spawn_root().add_child(molotov)
        molotov.global_position = global_position

        var offset: Vector2 = Vector2(randf_range(-80, 80), randf_range(-80, 80))
        var final_target: Vector2 = target_pos + offset
        if molotov.has_method("setup"):
            molotov.setup(final_target, phase2_damage, phase2_fire_duration)




func _attack_driveby() -> void :
    if CarScene == null:
        return
    var p: = player as Node2D
    if p == null:
        return

    var car: Node = CarScene.instantiate()
    if car:
        _get_spawn_root().add_child(car)

        var viewport_rect: Rect2 = get_viewport_rect()
        var cam: Camera2D = get_viewport().get_camera_2d()
        var cam_pos: Vector2 = cam.global_position if cam else p.global_position
        var spawn_y: float = cam_pos.y - viewport_rect.size.y * 0.4
        var spawn_x: float = cam_pos.x - viewport_rect.size.x * 0.6
        car.global_position = Vector2(spawn_x, spawn_y)
        if car.has_method("setup"):
            car.setup(phase3_car_speed, phase3_bullet_damage, viewport_rect.size.x * 1.5)




func _play_sfx(key: String, stream: AudioStream) -> void :
    if key in ["entry","entry1","entry2","intro","roar"] and stream:
        var entrance=AudioStreamPlayer.new()
        entrance.name="Entrance"+key
        entrance.stream=stream
        if AudioServer.get_bus_index("SFX")>=0: entrance.bus="SFX"
        entrance.volume_db=-5.0
        add_child(entrance)
        entrance.play()
        return
    if stream == null:
        return
    if _sfx_players.has(key):
        var existing: AudioStreamPlayer = _sfx_players[key] as AudioStreamPlayer
        if existing and is_instance_valid(existing):
            existing.stop()
            existing.stream = stream
            existing.play()
            return
    var asp: = AudioStreamPlayer.new()
    asp.stream = stream
    asp.bus = "SFX"
    asp.volume_db = -5.0
    add_child(asp)
    asp.play()
    _sfx_players[key] = asp

func _exit_tree() -> void :
    for key: String in _sfx_players.keys():
        var asp: AudioStreamPlayer = _sfx_players[key] as AudioStreamPlayer
        if asp and is_instance_valid(asp):
            asp.stop()
