extends "res://Enemy/enemy.gd"








const BoneProjectileScene: PackedScene = preload("res://Enemy/doom_bone_projectile.tscn")
const GhostProjectileScene: PackedScene = preload("res://Enemy/doom_ghost_projectile.tscn")
const FearSpiritScene: PackedScene = preload("res://Enemy/doom_fear_spirit.tscn")

const SFX_INTRO: AudioStream = preload("res://Audio/SoundEffect/Demon_Your_Soul_is_mine-BlueMann-1903732045.mp3")
const SFX_BONE: AudioStream = preload("res://Audio/SoundEffect/bone-break-sfx-393835.mp3")
const SFX_GHOST: AudioStream = preload("res://Audio/SoundEffect/ghost-horror-sound-382709.mp3")
const SFX_SOUL: AudioStream = preload("res://Audio/SoundEffect/soul-steal-02-43483.mp3")

@export var attack_cooldown: float = 3.0

@export var phase1_damage: int = 10
@export var phase1_speed: float = 220.0
@export var phase1_spread_radians: float = 0.35

@export var phase2_damage: int = 8
@export var phase2_speed: float = 170.0


@export var phase2_spiral_duration: float = 2.0
@export var phase2_spawn_interval: float = 0.05
@export var phase2_radial_speed: float = 130.0
@export var phase2_angular_speed: float = 7.5
@export var phase2_angle_step: float = 0.55
@export var phase2_total_ghosts: int = 10
@export var phase2_start_radius: float = 8.0

@export var phase3_damage: int = 6
@export var phase3_speed: float = 140.0
@export var phase3_count: int = 5
@export var fear_duration: float = 2.0

var _max_hp: float = 1.0
var _phase: int = 1
var _phase2_entered: bool = false
var _phase3_entered: bool = false
var _attack_running: bool = false
var _sfx_players: Dictionary = {}

func _ready() -> void :
    super._ready()
    _max_hp = max(float(hp), 1.0)
    _phase = 1
    _play_sfx("intro", SFX_INTRO)
    call_deferred("_attack_loop")

func _physics_process(delta: float) -> void :
    super._physics_process(delta)
    _check_phase_progress()

func _check_phase_progress() -> void :
    if not _phase2_entered and hp <= _max_hp * 0.66:
        _phase2_entered = true
        _phase = 2
        movement_speed *= 1.08
    if not _phase3_entered and hp <= _max_hp * 0.33:
        _phase3_entered = true
        _phase = 3
        movement_speed *= 1.12

func _attack_loop() -> void :
    while is_inside_tree():
        if get_tree() == null or get_tree().paused:
            await get_tree().process_frame
            continue
        if _attack_running:
            await get_tree().process_frame
            continue
        _attack_running = true
        await _run_phase_attack()
        _attack_running = false
        await get_tree().create_timer(attack_cooldown).timeout

func _run_phase_attack() -> void :

    await _attack_bone_arc()

    if _phase >= 2:
        await get_tree().create_timer(0.4).timeout
        await _attack_ghost_barrage()

    if _phase >= 3:
        await get_tree().create_timer(0.5).timeout
        await _attack_fear_spirits()

func _attack_bone_arc() -> void :
    _play_sfx("bone", SFX_BONE)
    var dir: Vector2 = Vector2.RIGHT
    if player:
        dir = global_position.direction_to(player.global_position)
    if dir == Vector2.ZERO:
        dir = Vector2.RIGHT
    var base_angle: float = dir.angle()
    var angles: Array[float] = [base_angle - phase1_spread_radians, base_angle, base_angle + phase1_spread_radians]
    for a in angles:
        var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,BoneProjectileScene)
        if proj:
            proj.global_position = global_position
            proj.call("setup", Vector2.from_angle(a), phase1_damage, phase1_speed)
            if get_parent():
                get_parent().add_child(proj)
    await get_tree().create_timer(0.35).timeout

func _attack_ghost_barrage() -> void :
    _play_sfx("ghost", SFX_GHOST)
    var base_angle: float = 0.0
    if player:
        var dir: Vector2 = global_position.direction_to(player.global_position)
        base_angle = dir.angle()


    var count: int = maxi(phase2_total_ghosts, 1)
    var step: float = TAU / float(count)

    var duration: float = max(phase2_spiral_duration, 0.1)
    var interval: float = max(phase2_spawn_interval, 0.0)
    if count > 1:
        interval = max(interval, duration / float(count))
    for i in range(count):
        var angle: float = base_angle + step * float(i)
        var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,GhostProjectileScene)
        if proj:
            proj.global_position = global_position

            proj.call("setup_spiral", angle, phase2_damage, phase2_speed, phase2_radial_speed, phase2_angular_speed, phase2_start_radius)
            if get_parent():
                get_parent().add_child(proj)
        if interval > 0.0:
            await get_tree().create_timer(interval).timeout
    await get_tree().create_timer(0.25).timeout

func _attack_fear_spirits() -> void :
    _play_sfx("soul", SFX_SOUL)
    var count: int = maxi(phase3_count, 1)
    for i in range(count):
        var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,FearSpiritScene)
        if proj:
            proj.global_position = global_position + Vector2(randf_range(-12.0, 12.0), randf_range(-12.0, 12.0))
            proj.call("setup", player, phase3_damage, phase3_speed, fear_duration)
            if get_parent():
                get_parent().add_child(proj)
        await get_tree().create_timer(0.08).timeout
    await get_tree().create_timer(0.4).timeout

func _get_sfx_player(key: String) -> AudioStreamPlayer2D:
    var node_name: = "SfxPlayer_" + key
    var sfx_player: = get_node_or_null(node_name) as AudioStreamPlayer2D
    if sfx_player == null:
        sfx_player = AudioStreamPlayer2D.new()
        sfx_player.name = node_name
        add_child(sfx_player)
    _sfx_players[key] = sfx_player
    return sfx_player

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
    var sfx_player: = _get_sfx_player(key)
    if not sfx_player.is_inside_tree():
        add_child(sfx_player)
    sfx_player.stream = stream
    sfx_player.play()
