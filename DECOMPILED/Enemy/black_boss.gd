extends "res://Enemy/enemy.gd"

const IceProjectileScene: PackedScene = preload("res://Enemy/ice_projectile.tscn")
const SpikeHazardScene: PackedScene = preload("res://Enemy/spike_hazard.tscn")
const IcetacleHazardScene: PackedScene = preload("res://Enemy/icetacle_hazard.tscn")

const PHASE1_FRAMES: = [
    preload("res://Textures/00_icicle_0.png"), 
    preload("res://Textures/01_icicle_0.png"), 
    preload("res://Textures/02_icicle_0.png"), 
    preload("res://Textures/03_icicle_0.png"), 
    preload("res://Textures/04_icicle_0.png"), 
    preload("res://Textures/05_icicle_0.png"), 
    preload("res://Textures/06_icicle_0.png"), 
    preload("res://Textures/07_icicle_0.png")
]

const PHASE2_FRAMES: = [
    preload("res://Textures/00_spikes.png"), 
    preload("res://Textures/01_spikes.png"), 
    preload("res://Textures/02_spikes.png"), 
    preload("res://Textures/03_spikes.png"), 
    preload("res://Textures/04_spikes.png"), 
    preload("res://Textures/05_spikes.png"), 
    preload("res://Textures/06_spikes.png"), 
    preload("res://Textures/07_spikes.png"), 
    preload("res://Textures/08_spikes.png"), 
    preload("res://Textures/09_spikes.png")
]

const PHASE3_FRAMES: = [
    preload("res://Textures/00_icetacle.png"), 
    preload("res://Textures/01_icetacle.png"), 
    preload("res://Textures/02_icetacle.png"), 
    preload("res://Textures/03_icetacle.png"), 
    preload("res://Textures/04_icetacle.png"), 
    preload("res://Textures/05_icetacle.png"), 
    preload("res://Textures/06_icetacle.png"), 
    preload("res://Textures/07_icetacle.png"), 
    preload("res://Textures/08_icetacle.png"), 
    preload("res://Textures/09_icetacle.png"), 
    preload("res://Textures/10_icetacle.png"), 
    preload("res://Textures/11_icetacle.png"), 
    preload("res://Textures/12_icetacle.png"), 
    preload("res://Textures/13_icetacle.png"), 
    preload("res://Textures/14_icetacle.png"), 
    preload("res://Textures/15_icetacle.png")
]

const SFX_ENTRY: = preload("res://Audio/SoundEffect/scary-laugh-3-123865.mp3")
const SFX_PHASE1: = preload("res://Audio/SoundEffect/iced-magic-1-378607.mp3")
const SFX_PHASE2: = preload("res://Audio/SoundEffect/ice-spell-impact-448563.mp3")
const SFX_PHASE3: = preload("res://Audio/SoundEffect/iced-magic-5-378605.mp3")

@export var attack_interval: float = 1.5
@export var volley_count: int = 3
@export var shots_per_volley: int = 5
@export var volley_spread_degrees: float = 12.0
@export var volley_gap: float = 4.0
@export var phase1_speed: float = 260.0
@export var phase1_damage: int = 8
@export var phase1_lifetime: float = 6.0

@export var phase2_hazards: int = 4
@export var phase2_gap: float = 2.0
@export var phase2_damage: int = 12
@export var phase2_lifetime: float = 3.5

@export var phase3_damage: int = 25
@export var phase3_lifetime: float = 5.0
@export var phase3_scale: float = 1.8

var _max_hp: float = 1.0
var _phase: int = 1
var _attack_timer: Timer
var _attack_running: bool = false
var _phase2_entered: bool = false
var _phase3_entered: bool = false
var _sfx_players: Dictionary = {}

func _ready() -> void :
    super._ready()
    _max_hp = max(float(hp), 1.0)
    _phase = 1
    _setup_attack_timer()
    _play_sfx("entry", SFX_ENTRY)

func _physics_process(delta: float) -> void :
    super._physics_process(delta)
    _check_phase_progress()

func _setup_attack_timer() -> void :
    _attack_timer = Timer.new()
    _attack_timer.wait_time = attack_interval
    _attack_timer.one_shot = false
    _attack_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
    add_child(_attack_timer)
    _attack_timer.timeout.connect(_on_attack_timer_timeout)
    _attack_timer.start()
    print("[black_boss] attack timer started, interval:", _attack_timer.wait_time)

func _check_phase_progress() -> void :
    if not _phase2_entered and hp <= _max_hp * 0.66:
        _enter_phase2()
    if not _phase3_entered and hp <= _max_hp * 0.33:
        _enter_phase3()

func _enter_phase2() -> void :
    _phase2_entered = true
    _phase = 2
    movement_speed *= 1.15
    enemy_damage += 1
    if hitBox:
        hitBox.damage = enemy_damage
    _play_sfx("phase2", SFX_PHASE2)

func _enter_phase3() -> void :
    _phase3_entered = true
    _phase = 3
    movement_speed *= 1.2
    enemy_damage += 2
    if hitBox:
        hitBox.damage = enemy_damage
    _play_sfx("phase3", SFX_PHASE3)

func _on_attack_timer_timeout() -> void :
    if _attack_running or get_tree().paused:
        return
    print("[black_boss] attack timer tick")
    _attack_running = true
    await _run_attack_sequence()
    _attack_running = false

func _run_attack_sequence() -> void :
    await _fire_phase1_volleys()
    if _phase >= 2:
        await get_tree().create_timer(0.5).timeout
        await _cast_spikes()
    if _phase >= 3:
        await get_tree().create_timer(0.8).timeout
        await _cast_icetacle()

func _fire_phase1_volleys() -> void :
    if not player:
        return
    _play_sfx("phase1", SFX_PHASE1)
    var dir: = global_position.direction_to(player.global_position)
    var spread: = deg_to_rad(volley_spread_degrees)
    for i in range(volley_count):
        _spawn_icicle_projectile_burst(dir, spread)
        await get_tree().create_timer(volley_gap).timeout

func _cast_spikes() -> void :
    _play_sfx("phase2", SFX_PHASE2)
    for i in range(phase2_hazards):
        _spawn_hazard(SpikeHazardScene, phase2_damage, phase2_lifetime, 1.0, _random_target_position(), "spikes")
        await get_tree().create_timer(phase2_gap).timeout

func _cast_icetacle() -> void :
    _play_sfx("phase3", SFX_PHASE3)
    var target_pos: Vector2 = player.global_position if player != null else global_position
    _spawn_hazard(IcetacleHazardScene, phase3_damage, phase3_lifetime, phase3_scale, target_pos, "icetacle")

func _spawn_icicle_projectile_burst(base_dir: Vector2, spread: float) -> void :
    var half: = (shots_per_volley - 1) * 0.5
    for i in range(shots_per_volley):
        var offset: = (i - half) * spread
        var dir: = base_dir.rotated(offset)
        _spawn_ice_projectile(PHASE1_FRAMES, dir, phase1_speed, phase1_damage, phase1_lifetime, true, 0.0, 1.0)

func _spawn_ice_projectile(frames: Array, direction: Vector2, speed_value: float, damage_value: int, lifetime_value: float, align_sprite: bool, homing_strength: float, scale_mult: float) -> void :
    if direction == Vector2.ZERO:
        direction = Vector2.RIGHT
    var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,IceProjectileScene)
    if proj is Area2D:
        proj.global_position = global_position
        proj.setup(frames, direction, speed_value, damage_value, null, homing_strength, align_sprite, lifetime_value, scale_mult)
        if get_parent():
            get_parent().add_child(proj)

func _spawn_hazard(scene: PackedScene, damage_value: int, lifetime_value: float, scale_mult: float, position_value: Vector2, anim_name: String) -> void :
    var hazard: Node = scene.instantiate()
    if hazard is Area2D:
        hazard.global_position = position_value
        hazard.z_index = 20
        hazard.setup([], damage_value, lifetime_value, scale_mult, anim_name)
        if get_parent():
            get_parent().add_child(hazard)

func _random_target_position(radius: float = 520.0) -> Vector2:
    var base: Vector2 = player.global_position if player != null else global_position
    var pos: = base + Vector2(randf_range( - radius, radius), randf_range( - radius, radius))
    return _clamp_to_view(pos)

func _clamp_to_view(pos: Vector2, margin: float = 48.0) -> Vector2:
    var viewport: = get_viewport()
    if viewport == null:
        return pos
    var cam: = viewport.get_camera_2d()
    if cam:
        var size: = viewport.get_visible_rect().size
        var rect_pos: = cam.global_position - size * 0.5
        var rect: = Rect2(rect_pos, size)
        var min_v: = rect.position + Vector2(margin, margin)
        var max_v: = rect.position + rect.size - Vector2(margin, margin)
        return Vector2(
            clamp(pos.x, min_v.x, max_v.x), 
            clamp(pos.y, min_v.y, max_v.y)
        )
    var rect: = viewport.get_visible_rect()
    var min_v: = rect.position + Vector2(margin, margin)
    var max_v: = rect.position + rect.size - Vector2(margin, margin)
    return Vector2(
        clamp(pos.x, min_v.x, max_v.x), 
        clamp(pos.y, min_v.y, max_v.y)
    )


func _get_sfx_player(key: String) -> AudioStreamPlayer2D:
    var node_name: = "SfxPlayer_" + key
    var player: = get_node_or_null(node_name) as AudioStreamPlayer2D
    if player == null:
        player = AudioStreamPlayer2D.new()
        player.name = node_name
        add_child(player)
    _sfx_players[key] = player
    return player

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
    var player: = _get_sfx_player(key)
    if not player.is_inside_tree():
        add_child(player)
    player.stream = stream
    player.play()
