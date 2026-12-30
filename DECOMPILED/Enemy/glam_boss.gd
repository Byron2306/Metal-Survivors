extends "res://Enemy/enemy.gd"






const ZalXProjectileScene: PackedScene = preload("res://Enemy/glam_zalx_projectile.tscn")
const ShineHazardScene: PackedScene = preload("res://Enemy/glam_shine_hazard.tscn")
const SpotlightAttackScene: PackedScene = preload("res://Enemy/glam_spotlight_attack.tscn")

const SFX_INTRO: AudioStream = preload("res://Audio/SoundEffect/starmaker.mp3")
const SFX_PHASE1_SHOT: AudioStream = preload("res://Audio/SoundEffect/sparkle-355937.mp3")
const SFX_PHASE2: AudioStream = preload("res://Audio/SoundEffect/shine-11-268907.mp3")

@export var volley_cooldown: float = 3.0
@export var volley_shot_gap: float = 0.18
@export var volley_spread_degrees: float = 10.0
@export var phase1_damage: int = 8
@export var phase1_speed: float = 520.0
@export var phase1_lifetime: float = 4.0

@export var between_phase_gap: float = 0.6

@export var phase2_hazards: int = 2
@export var phase2_damage: int = 10
@export var phase2_duration: float = 4.0

@export var phase3_duration: float = 6.0

@export var first_attack_delay: float = 0.8
@export var debug_attacks: bool = false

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
    _attack_timer.wait_time = max(volley_cooldown, 0.05)
    _attack_timer.one_shot = false
    _attack_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
    add_child(_attack_timer)
    _attack_timer.timeout.connect(_on_attack_timer_timeout)
    _attack_timer.start()

func _on_attack_timer_timeout() -> void :
    if _attack_running or get_tree().paused:
        return
    _attack_running = true
    await _run_attack_sequence()
    _attack_running = false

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
    await _attack_phase1_volley()

    if _phase >= 2:
        await get_tree().create_timer(max(between_phase_gap, 0.0)).timeout
        await _attack_phase2_hazards()

    if _phase >= 3:
        await get_tree().create_timer(max(between_phase_gap, 0.0)).timeout
        await _attack_phase3_spotlight()

func _get_spawn_root() -> Node:
    if get_parent() != null:
        return get_parent()
    if get_tree() != null and get_tree().current_scene != null:
        return get_tree().current_scene
    return self

func _attack_phase1_volley() -> void :
    if ZalXProjectileScene == null:
        return
    var p: = player as Node2D
    var base_dir: Vector2 = Vector2.RIGHT
    if p:
        base_dir = global_position.direction_to(p.global_position)
    if base_dir == Vector2.ZERO:
        base_dir = Vector2.RIGHT

    var spread: float = deg_to_rad(volley_spread_degrees)
    for i in range(3):
        var offset: float = (float(i) - 1.0) * spread
        var dir: Vector2 = base_dir.rotated(offset)
        _spawn_zalx(dir)
        _play_sfx("phase1_shot", SFX_PHASE1_SHOT)
        if i < 2:
            await get_tree().create_timer(max(volley_shot_gap, 0.01)).timeout

func _spawn_zalx(dir: Vector2) -> void :
    var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,ZalXProjectileScene)
    if proj:
        _get_spawn_root().add_child(proj)
        if proj is Node2D:
            (proj as Node2D).z_index = 200
        proj.global_position = global_position
        proj.call_deferred("setup", dir, phase1_damage, phase1_speed, phase1_lifetime)

func _attack_phase2_hazards() -> void :
    _play_sfx("phase2", SFX_PHASE2)
    if ShineHazardScene == null:
        return
    for i in range(max(phase2_hazards, 1)):
        _spawn_shine_hazard(_random_view_position())
    await get_tree().create_timer(max(phase2_duration, 0.05)).timeout

func _spawn_shine_hazard(pos: Vector2) -> void :
    var h: Node = ShineHazardScene.instantiate()
    if h:
        _get_spawn_root().add_child(h)
        if h is Node2D:
            (h as Node2D).z_index = 150
        h.global_position = pos
        h.call_deferred("setup", phase2_damage, phase2_duration)

func _attack_phase3_spotlight() -> void :
    if SpotlightAttackScene == null:
        return
    var node: Node = SpotlightAttackScene.instantiate()
    if node:
        _get_spawn_root().add_child(node)

        node.call_deferred("set", "duration", phase3_duration)
        await get_tree().create_timer(max(phase3_duration, 0.05)).timeout

func _random_view_position(margin_pixels: float = 72.0) -> Vector2:
    var vp: = get_viewport()
    if vp == null:
        return global_position
    var cam: = vp.get_camera_2d()
    if cam == null:
        return global_position
    var size: Vector2 = vp.get_visible_rect().size
    var zoom: Vector2 = cam.zoom
    if zoom.x == 0.0:
        zoom.x = 1.0
    if zoom.y == 0.0:
        zoom.y = 1.0
    var center: Vector2 = cam.get_screen_center_position()
    var half: Vector2 = (size * 0.5) / zoom
    var rect: = Rect2(center - half, size / zoom)
    var margin: Vector2 = Vector2(margin_pixels / zoom.x, margin_pixels / zoom.y)
    var min_v: = rect.position + margin
    var max_v: = rect.position + rect.size - margin
    return Vector2(randf_range(min_v.x, max_v.x), randf_range(min_v.y, max_v.y))

func _get_sfx_player(key: String) -> AudioStreamPlayer2D:
    var node_name: = "SfxPlayer_" + key
    var p: = get_node_or_null(node_name) as AudioStreamPlayer2D
    if p == null:
        p = AudioStreamPlayer2D.new()
        p.name = node_name
        add_child(p)
    _sfx_players[key] = p
    return p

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
    if not stream:
        return
    var p: = _get_sfx_player(key)
    if not p.is_inside_tree():
        add_child(p)
    p.stream = stream
    p.play()
