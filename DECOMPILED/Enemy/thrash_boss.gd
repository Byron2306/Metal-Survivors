extends "res://Enemy/enemy.gd"

const BulletScene: PackedScene = preload("res://Enemy/machine_bullet.tscn")
const MissileScene: PackedScene = preload("res://Enemy/missile_projectile.tscn")
const BeamScene: PackedScene = preload("res://Enemy/boss_beam.tscn")

const BULLET_FRAMES: Array[Texture2D] = [preload("res://Textures/M484BulletCollection1.png")]
const MISSILE_FRAMES: Array[Texture2D] = [preload("res://Textures/all-missiles.png")]

const SFX_ENTRY_1: AudioStream = preload("res://Audio/SoundEffect/optimus_prime_end_of_you.mp3")
const SFX_ENTRY_2: AudioStream = preload("res://Audio/SoundEffect/robot.ogg")
const SFX_PHASE1: AudioStream = preload("res://Audio/SoundEffect/minigun2.ogg")
const SFX_PHASE2_LAUNCH: AudioStream = preload("res://Audio/SoundEffect/rlauncher.ogg")
const SFX_PHASE2_IMPACT: AudioStream = preload("res://Audio/SoundEffect/explosion.ogg")
const SFX_PHASE3: AudioStream = preload("res://Audio/SoundEffect/slimeball.wav")

@export var attack_interval: float = 3.0
@export var phase1_shots_per_volley: int = 3
@export var phase1_shot_gap: float = 0.15
@export var phase1_speed: float = 320.0
@export var phase1_damage: int = 7
@export var phase1_spread_degrees: float = 6.0

@export var phase2_shots_per_volley: int = 2
@export var phase2_shot_gap: float = 2.0
@export var phase2_speed: float = 280.0
@export var phase2_damage: int = 16
@export var phase2_explosion_damage: int = 26
@export var phase2_lifetime: float = 6.0

@export var phase3_beam_damage: int = 18
@export var phase3_beam_length: float = 1400.0
@export var phase3_beam_duration: float = 1.2
@export var phase3_beam_arc_degrees: float = 20.0
@export var phase3_beam_thickness: float = 32.0
@export var phase3_beam_damage_interval: float = 0.15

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
    _play_entry_vo()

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

func _check_phase_progress() -> void :
    if not _phase2_entered and hp <= _max_hp * 0.66:
        _enter_phase2()
    if not _phase3_entered and hp <= _max_hp * 0.33:
        _enter_phase3()

func _enter_phase2() -> void :
    _phase2_entered = true
    _phase = 2
    movement_speed *= 1.1
    enemy_damage += 1
    if hitBox:
        hitBox.damage = enemy_damage
    _play_sfx("phase2", SFX_PHASE2_LAUNCH)

func _enter_phase3() -> void :
    _phase3_entered = true
    _phase = 3
    movement_speed *= 1.15
    enemy_damage += 2
    if hitBox:
        hitBox.damage = enemy_damage
    _play_sfx("phase3", SFX_PHASE3)

func _play_entry_vo() -> void :
    _play_sfx("entry1", SFX_ENTRY_1)
    await get_tree().create_timer(0.1).timeout
    _play_sfx("entry2", SFX_ENTRY_2)

func _on_attack_timer_timeout() -> void :
    if _attack_running or get_tree().paused:
        return
    _attack_running = true
    await _run_attack_sequence()
    _attack_running = false

func _run_attack_sequence() -> void :
    await _fire_phase1_volley()
    if _phase >= 2:
        await get_tree().create_timer(0.4).timeout
        await _fire_phase2_missiles()
    if _phase >= 3:
        await get_tree().create_timer(0.6).timeout
        await _fire_phase3_beam()

func _fire_phase1_volley() -> void :
    if not player:
        return
    var dir: = global_position.direction_to(player.global_position)
    var spread: = deg_to_rad(phase1_spread_degrees)
    var half: = (phase1_shots_per_volley - 1) * 0.5
    for i in range(phase1_shots_per_volley):
        var offset: = (i - half) * spread
        var shot_dir: = dir.rotated(offset)
        _play_sfx("phase1", SFX_PHASE1)
        _spawn_bullet(shot_dir)
        if i < phase1_shots_per_volley - 1:
            await get_tree().create_timer(phase1_shot_gap).timeout

func _fire_phase2_missiles() -> void :
    if not player:
        return
    var dir: = global_position.direction_to(player.global_position)
    for i in range(phase2_shots_per_volley):
        _play_sfx("phase2_launch", SFX_PHASE2_LAUNCH)
        _spawn_missile(dir)
        if i < phase2_shots_per_volley - 1:
            await get_tree().create_timer(phase2_shot_gap).timeout

func _fire_phase3_beam() -> void :
    var dir: Vector2 = Vector2.RIGHT
    if player:
        dir = global_position.direction_to(player.global_position)
    var beam: Node = BeamScene.instantiate()
    if beam is Area2D:
        if get_parent():
            get_parent().add_child(beam)
        beam.global_position = global_position
        beam.set("damage", phase3_beam_damage)
        beam.set("duration", phase3_beam_duration)
        beam.set("damage_interval", phase3_beam_damage_interval)
        beam.set("thickness", phase3_beam_thickness)
        beam.set("max_length", phase3_beam_length)
        beam.set("arc_angle", deg_to_rad(phase3_beam_arc_degrees))
        var arc_up: = randf() > 0.5
        beam.call("setup", dir, phase3_beam_length, arc_up)
    _play_sfx("phase3", SFX_PHASE3)

func _spawn_bullet(direction: Vector2) -> void :
    var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,BulletScene)
    if proj is Area2D:
        proj.global_position = global_position
        proj.call("setup", BULLET_FRAMES, direction, phase1_speed, phase1_damage, null, 0.0, true, 5.5, 1.0)
        if get_parent():
            get_parent().add_child(proj)

func _spawn_missile(direction: Vector2) -> void :
    var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,MissileScene)
    if proj is Area2D:
        proj.global_position = global_position

        proj.call("setup", MISSILE_FRAMES, direction, phase2_speed, 0, phase2_explosion_damage, phase2_lifetime, true, 1.0, SFX_PHASE2_IMPACT)
        if get_parent():
            get_parent().add_child(proj)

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
