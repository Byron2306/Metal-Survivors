extends "res://Enemy/enemy.gd"








const ProjectileScene: PackedScene = preload("res://Enemy/indus_projectile.tscn")
const AuraScene: PackedScene = preload("res://Enemy/indus_aura.tscn")
const GlitchScene: PackedScene = preload("res://Enemy/indus_glitch.tscn")

const SFX_INTRO: AudioStream = preload("res://Audio/SoundEffect/bending-voice-85309.mp3")
const SFX_PROJECTILE: AudioStream = preload("res://Audio/SoundEffect/sci-fi-weapon-shoot-firing-pulse-tm-01-233821.mp3")
const SFX_AURA: AudioStream = preload("res://Audio/SoundEffect/sc-dark-energy-42466.mp3")
const SFX_GLITCH: AudioStream = preload("res://Audio/SoundEffect/glitch-effect-3-397981.mp3")

@export var attack_interval: float = 4.0
@export var between_phase_gap: float = 0.5


@export var phase1_projectile_count: int = 3
@export var phase1_projectile_gap: float = 0.15
@export var phase1_damage: int = 10
@export var phase1_speed: float = 350.0


@export var phase2_damage: int = 15
@export var phase2_grow_time: float = 2.0
@export var phase2_max_radius: float = 800.0


@export var phase3_disable_duration: float = 8.0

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

    await _attack_projectile_volley()

    if _phase >= 2:
        await get_tree().create_timer(max(between_phase_gap, 0.0)).timeout
        await _attack_aura()

    if _phase >= 3:
        await get_tree().create_timer(max(between_phase_gap, 0.0)).timeout
        await _attack_glitch()

func _get_spawn_root() -> Node:
    if get_parent() != null:
        return get_parent()
    if get_tree() != null and get_tree().current_scene != null:
        return get_tree().current_scene
    return self

func _attack_projectile_volley() -> void :
    if ProjectileScene == null:
        return
    var p: = player as Node2D
    if p == null:
        return

    for i in range(phase1_projectile_count):
        _play_sfx("projectile", SFX_PROJECTILE)
        _spawn_projectile(p.global_position)
        if i < phase1_projectile_count - 1:
            await get_tree().create_timer(max(phase1_projectile_gap, 0.05)).timeout

func _spawn_projectile(target_pos: Vector2) -> void :
    var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,ProjectileScene)
    if proj:
        _get_spawn_root().add_child(proj)
        proj.global_position = global_position
        proj.call_deferred("setup", target_pos, phase1_damage, phase1_speed)

func _attack_aura() -> void :
    if AuraScene == null:
        return


    var aura: Node = AuraScene.instantiate()
    if aura:
        add_child(aura)
        aura.call_deferred("setup", phase2_damage, phase2_grow_time, phase2_max_radius)


    await get_tree().create_timer(phase2_grow_time + 0.5).timeout

func _attack_glitch() -> void :
    if GlitchScene == null:
        return
    var p: = player as Node2D
    if p == null:
        return


    var glitch: Node = GlitchScene.instantiate()
    if glitch:
        _get_spawn_root().add_child(glitch)
        glitch.call_deferred("setup", phase3_disable_duration)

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
