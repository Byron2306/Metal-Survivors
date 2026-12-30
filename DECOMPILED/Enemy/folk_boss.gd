extends "res://Enemy/enemy.gd"






const PoisonCloudScene: PackedScene = preload("res://Enemy/folk_poison_cloud.tscn")
const QuakeWaveScene: PackedScene = preload("res://Enemy/folk_quake_wave_projectile.tscn")
const OverheadStrikeScene: PackedScene = preload("res://Enemy/folk_overhead_strike_projectile.tscn")

const SFX_INTRO: AudioStream = preload("res://Audio/SoundEffect/442568-nazza01-lumbering-tree-monster-1_3oCyJ9FB.mp3")
const SFX_PHASE1: AudioStream = preload("res://Audio/SoundEffect/short-gas-leak-98286.mp3")
const SFX_PHASE2: AudioStream = preload("res://Audio/SoundEffect/earthquake-rumble-amp-cracking-379298.mp3")
const SFX_PHASE3: AudioStream = preload("res://Audio/SoundEffect/ground-impact-352053.mp3")

@export var attack_interval: float = 4.0
@export var between_phase_gap: float = 3.0

@export var phase1_poison_duration: float = 4.0
@export var phase1_cloud_speed: float = 90.0
@export var phase1_cloud_lifetime: float = 2.8

@export var phase2_damage: int = 10
@export var phase2_speed: float = 260.0
@export var phase2_lifetime: float = 2.8

@export var phase3_damage: int = 14
@export var phase3_speed: float = 520.0
@export var phase3_spawn_height: float = 150.0
@export var phase3_lifetime: float = 2.0
@export var phase3_windup: float = 0.65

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
    _next_cast=0.65

func _physics_process(delta: float) -> void :
    super._physics_process(delta)
    _check_phase_progress()
    _cast_cycle(delta)

func _check_phase_progress() -> void :
    if not _phase2_entered and hp <= _max_hp * 0.66:
        _phase2_entered = true
        _phase = 2
        _pending.append(2)
        _next_cast=minf(_next_cast,0.48)
        movement_speed *= 1.08
    if not _phase3_entered and hp <= _max_hp * 0.33:
        _phase3_entered = true
        _phase = 3
        _pending.append(3)
        _next_cast=minf(_next_cast,0.48)
        movement_speed *= 1.12

var _next_cast=0.65
var _pending: Array[int]=[]
var _rotation=0

func _cast_cycle(delta):
    if not is_instance_valid(player) or hp<=0: return
    _next_cast-=delta
    if _next_cast>0: return
    var attack=_rotation%_phase+1
    if not _pending.is_empty():
        attack=_pending.pop_front()
        _rotation=0
    else:
        _rotation+=1
    match attack:
        1: _attack_poison_cloud()
        2: _attack_quake_wave()
        3: _attack_overhead_strike()
    _next_cast=attack_interval if attack==_phase else between_phase_gap
    if not _pending.is_empty(): _next_cast=1.35

func _attack_poison_cloud() -> void :
    _play_sfx("phase1", SFX_PHASE1)
    if PoisonCloudScene == null:
        return
    var dir: Vector2 = Vector2.RIGHT
    var p: = player as Node2D
    if p:
        dir = global_position.direction_to(p.global_position)
    var proj: Node = PoisonCloudScene.instantiate()
    if proj:
        get_parent().add_child(proj)
        proj.global_position = global_position
        proj.call("setup", dir, phase1_poison_duration, phase1_cloud_speed, phase1_cloud_lifetime)

func _attack_quake_wave() -> void :
    _play_sfx("phase2", SFX_PHASE2)
    if QuakeWaveScene == null:
        return
    var dir: Vector2 = Vector2.RIGHT
    var p: = player as Node2D
    if p:
        dir = global_position.direction_to(p.global_position)
    if dir == Vector2.ZERO:
        dir = Vector2.RIGHT
    var proj: Node = preload("res://Utility/crowd_limit.gd").launch(self,QuakeWaveScene)
    if proj:
        get_parent().add_child(proj)
        proj.global_position = global_position
        proj.call("setup", dir, phase2_damage, phase2_speed, phase2_lifetime)

func _attack_overhead_strike() -> void :
    _play_sfx("phase3", SFX_PHASE3)
    if OverheadStrikeScene == null:
        return
    var p: = player as Node2D
    if p == null:
        return
    var target_pos: Vector2 = p.global_position
    var proj: Node = OverheadStrikeScene.instantiate()
    if proj:
        get_parent().add_child(proj)
        proj.set_meta("aim", target_pos)
        proj.setup(target_pos, phase3_spawn_height, phase3_damage, phase3_speed, phase3_lifetime, phase3_windup)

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
