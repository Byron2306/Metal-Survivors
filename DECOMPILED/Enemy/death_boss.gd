extends "res://Enemy/enemy.gd"


const ProjectileSceneP1: PackedScene = preload("res://Enemy/blood_projectile_phase1.tscn")
const ProjectileSceneP2: PackedScene = preload("res://Enemy/blood_projectile_phase2.tscn")
const ProjectileSceneP3: PackedScene = preload("res://Enemy/blood_projectile_phase3.tscn")

const SFX_PHASE1: = preload("res://Audio/SoundEffect/Magic Missiles.wav")
const SFX_PHASE2: = preload("res://Audio/SoundEffect/Magic Smite.wav")
const SFX_PHASE3: = preload("res://Audio/SoundEffect/magic-burst-452852.mp3")
const SFX_ENTRY: = preload("res://Audio/SoundEffect/evilvoice-burnit-102056.mp3")

@export var attack_interval: float = 4.0
@export var phase2_attack_interval: float = 2.4
@export var phase3_attack_interval: float = 1.8
@export var phase1_speed: float = 260.0
@export var phase2_speed: float = 210.0
@export var phase3_speed: float = 150.0
@export var phase1_damage: int = 6
@export var phase2_damage: int = 8
@export var phase3_damage: int = 14
@export var phase1_scale: float = 1.0
@export var phase2_scale: float = 0.9
@export var phase3_scale: float = 1.35
@export var projectile_lifetime: float = 6.0
@export var homing_lifetime: float = 8.0
@export var homing_turn_rate: float = 2.6

var _max_hp: float = 1.0
var _phase: int = 1
var _attack_timer: Timer
var _attack_running: bool = false
var _phase2_entered: bool = false
var _phase3_entered: bool = false
var _sfx_players: Dictionary = {}

@onready var _anim_player: AnimationPlayer = $AnimationPlayer
@onready var _sprite: Sprite2D = $Sprite2D

func _ready() -> void :
    super._ready()
    _max_hp = max(float(hp), 1.0)
    _phase = 1
    _setup_attack_timer()
    _set_phase_animation()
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
    print("[death_boss] attack timer started, interval:", _attack_timer.wait_time)

func _check_phase_progress() -> void :
    if not _phase2_entered and hp <= _max_hp * 0.66:
        _enter_phase2()
    if not _phase3_entered and hp <= _max_hp * 0.33:
        _enter_phase3()

func _enter_phase2() -> void :
    _phase2_entered = true
    _phase = 2
    movement_speed *= 1.2
    enemy_damage += 1
    if hitBox:
        hitBox.damage = enemy_damage
    if _attack_timer:
        _attack_timer.wait_time = phase2_attack_interval
    _set_phase_animation()
    _play_sfx("phase2", SFX_PHASE2)

func _enter_phase3() -> void :
    _phase3_entered = true
    _phase = 3
    movement_speed *= 1.25
    enemy_damage += 2
    if hitBox:
        hitBox.damage = enemy_damage
    if _attack_timer:
        _attack_timer.wait_time = phase3_attack_interval
    _set_phase_animation()
    _play_sfx("phase3", SFX_PHASE3)

func _on_attack_timer_timeout() -> void :
    if _attack_running or get_tree().paused:
        return
    print("[death_boss] attack timer tick")
    _attack_running = true
    await _run_attack_sequence()
    _attack_running = false

func _run_attack_sequence() -> void :
    await _fire_phase1_volley()
    if _phase >= 2:
        await get_tree().create_timer(0.35).timeout
        await _fire_phase2_arc()
    if _phase >= 3:
        await get_tree().create_timer(0.45).timeout
        await _fire_phase3_super()

func _fire_phase1_volley() -> void :
    if not player:
        return
    _play_sfx("phase1", SFX_PHASE1)
    var dir: = global_position.direction_to(player.global_position)
    var volleys: = 1
    var shots_per_volley: = 3
    var spread: = deg_to_rad(12.0)
    for i in range(volleys):
        _spawn_targeted_burst(ProjectileSceneP1, dir, shots_per_volley, spread, phase1_speed, phase1_damage, projectile_lifetime, "phase1")
        await get_tree().create_timer(0.4).timeout

func _fire_phase2_arc() -> void :
    _play_sfx("phase2", SFX_PHASE2)
    var shots: = 12
    for i in range(shots):
        var angle: = TAU * (float(i) / float(shots))
        var dir: = Vector2.RIGHT.rotated(angle)
        _spawn_projectile(ProjectileSceneP2, dir, phase2_speed, phase2_damage, projectile_lifetime, false, 0.0, true, phase2_scale, "phase2")

func _fire_phase3_super() -> void :
    _play_sfx("phase3", SFX_PHASE3)
    var dir: Vector2 = Vector2.RIGHT
    if player:
        dir = global_position.direction_to(player.global_position)
    _spawn_projectile(ProjectileSceneP3, dir, phase3_speed, phase3_damage, homing_lifetime, true, homing_turn_rate, false, phase3_scale, "phase3")

func _spawn_targeted_burst(scene: PackedScene, base_dir: Vector2, shots: int, spread: float, speed_value: float, damage_value: int, lifetime_value: float, anim_name: String) -> void :
    var half: = (shots - 1) * 0.5
    for i in range(shots):
        var offset: = (i - half) * spread
        var dir: = base_dir.rotated(offset)
        _spawn_projectile(scene, dir, speed_value, damage_value, lifetime_value, false, 0.0, true, phase1_scale, anim_name)

func _spawn_projectile(scene: PackedScene, direction: Vector2, speed_value: float, damage_value: int, lifetime_value: float, homing: bool, homing_strength: float, align_sprite: bool, scale_mult: float, anim_name: String = "phase1") -> void :
    if direction == Vector2.ZERO:
        direction = Vector2.RIGHT
    var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,scene)
    if proj is Area2D:
        proj.global_position = global_position
        var target_player: Node2D = player if homing else null
        proj.setup([], direction, speed_value, damage_value, target_player, homing_strength, align_sprite, lifetime_value, scale_mult, anim_name)
        if get_parent():
            get_parent().add_child(proj)

func _set_phase_animation() -> void :
    if _anim_player == null or _sprite == null:
        return
    var anim_name: = "walk"
    if _phase >= 3 and _anim_player.has_animation("walk_phase3"):
        anim_name = "walk_phase3"
    elif _phase == 2 and _anim_player.has_animation("walk_phase2"):
        anim_name = "walk_phase2"
    elif _anim_player.has_animation("walk"):
        anim_name = "walk"
    _anim_player.play(anim_name)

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
