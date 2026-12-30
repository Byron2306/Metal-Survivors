extends "res://Enemy/enemy.gd"








const MeteorScene: PackedScene = preload("res://Enemy/prog_meteor.tscn")
const SlimePuddleScene: PackedScene = preload("res://Enemy/prog_slime_puddle.tscn")
const ConfusionEyeScene: PackedScene = preload("res://Enemy/prog_confusion_eye.tscn")

const SFX_INTRO: AudioStream = preload("res://Audio/SoundEffect/alien-scary-space-vibration-sound-with-ticks-243324.mp3")
const SFX_METEOR_SWOOSH: AudioStream = preload("res://Audio/SoundEffect/swoosh-023-454830.mp3")
const SFX_METEOR_IMPACT: AudioStream = preload("res://Audio/SoundEffect/sound-design-elements-impact-sfx-ps-060-333118.mp3")
const SFX_SLIME: AudioStream = preload("res://Audio/SoundEffect/slime-splat-1-219248.mp3")
const SFX_EYE: AudioStream = preload("res://Audio/SoundEffect/science-fiction-effect-001-305465.mp3")

@export var attack_interval: float = 4.0
@export var between_phase_gap: float = 0.5

@export var phase1_meteor_count: int = 3
@export var phase1_meteor_gap: float = 0.25
@export var phase1_damage: int = 12
@export var phase1_fall_speed: float = 600.0
@export var phase1_spawn_radius: float = 180.0

@export var phase2_puddle_count: int = 3
@export var phase2_puddle_gap: float = 0.3
@export var phase2_damage: int = 8
@export var phase2_duration: float = 4.0
@export var phase2_spawn_radius: float = 150.0

@export var phase3_damage: int = 0
@export var phase3_confusion_duration: float = 5.0
@export var phase3_grow_time: float = 2.5
@export var phase3_final_scale: float = 3.0
@export var phase3_spawn_radius: float = 120.0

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

    await _attack_meteor_strike()

    if _phase >= 2:
        await get_tree().create_timer(max(between_phase_gap, 0.0)).timeout
        await _attack_slime_puddles()

    if _phase >= 3:
        await get_tree().create_timer(max(between_phase_gap, 0.0)).timeout
        await _attack_confusion_eye()

func _get_spawn_root() -> Node:
    if get_parent() != null:
        return get_parent()
    if get_tree() != null and get_tree().current_scene != null:
        return get_tree().current_scene
    return self

func _attack_meteor_strike() -> void :
    if MeteorScene == null:
        return
    var p: = player as Node2D
    if p == null:
        return

    for i in range(phase1_meteor_count):
        _play_sfx("meteor_swoosh", SFX_METEOR_SWOOSH)
        var target_pos: = _random_position_near(p.global_position, phase1_spawn_radius)
        _spawn_meteor(target_pos)
        if i < phase1_meteor_count - 1:
            await get_tree().create_timer(max(phase1_meteor_gap, 0.05)).timeout

func _spawn_meteor(target_pos: Vector2) -> void :
    var meteor: Node = preload("res://Utility/crowd_limit.gd").launch(self,MeteorScene)
    if meteor:
        _get_spawn_root().add_child(meteor)
        meteor.call_deferred("setup", target_pos, phase1_damage, phase1_fall_speed, SFX_METEOR_IMPACT)

func _attack_slime_puddles() -> void :
    if SlimePuddleScene == null:
        return
    var p: = player as Node2D
    if p == null:
        return

    for i in range(phase2_puddle_count):
        _play_sfx("slime", SFX_SLIME)
        var target_pos: = _random_position_near(p.global_position, phase2_spawn_radius)
        _spawn_slime_puddle(target_pos)
        if i < phase2_puddle_count - 1:
            await get_tree().create_timer(max(phase2_puddle_gap, 0.05)).timeout

func _spawn_slime_puddle(pos: Vector2) -> void :
    var puddle: Node = SlimePuddleScene.instantiate()
    if puddle:
        _get_spawn_root().add_child(puddle)
        puddle.global_position = pos
        puddle.call_deferred("setup", phase2_damage, phase2_duration)

func _attack_confusion_eye() -> void :
    if ConfusionEyeScene == null:
        return
    var p: = player as Node2D
    if p == null:
        return

    _play_sfx("eye", SFX_EYE)
    var target_pos: = _random_position_near(p.global_position, phase3_spawn_radius)
    _spawn_confusion_eye(target_pos)

func _spawn_confusion_eye(pos: Vector2) -> void :
    var eye: Node = ConfusionEyeScene.instantiate()
    if eye:
        _get_spawn_root().add_child(eye)
        eye.global_position = pos
        eye.call_deferred("setup", phase3_confusion_duration, phase3_grow_time, phase3_final_scale)

func _random_position_near(center: Vector2, radius: float) -> Vector2:
    var offset: = Vector2(randf_range( - radius, radius), randf_range( - radius, radius))
    return _clamp_to_view(center + offset)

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
    return pos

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
