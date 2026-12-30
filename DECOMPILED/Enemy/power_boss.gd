extends "res://Enemy/enemy.gd"








const DragonfireScene: PackedScene = preload("res://Enemy/dragonfire_breath.tscn")
const ClawAttackScene: PackedScene = preload("res://Enemy/claw_attack.tscn")
const WingGustScene: PackedScene = preload("res://Enemy/wing_gust.tscn")

const SFX_ROAR: = preload("res://Audio/SoundEffect/epic-dragon-roar-364481.mp3")
const SFX_FIRE: = preload("res://Audio/SoundEffect/dragon-breathes-fire-1-191085.mp3")
const SFX_CLAW: = preload("res://Audio/SoundEffect/attack-release-384909.mp3")
const SFX_GUST: = preload("res://Audio/SoundEffect/quick-whoosh-405448.mp3")

@export var attack_interval: float = 2.0
@export var phase1_damage: int = 8
@export var phase1_duration: float = 7.0
@export var attack_cooldown: float = 3.0
@export var phase2_damage: int = 15
@export var phase3_damage: int = 25
@export var phase3_max_scale: float = 1.7



@export var mouth_offset_right: Vector2 = Vector2(70, -48)



@export var use_mouth_pivot_markers: bool = true
@export var mouth_pivot_right_path: NodePath = NodePath("MouthPivotRight")
@export var mouth_pivot_left_path: NodePath = NodePath("MouthPivotLeft")

var _max_hp: float = 1.0
var _phase: int = 1
var _attack_running: bool = false
var _phase2_entered: bool = false
var _phase3_entered: bool = false
var _sfx_players: Dictionary = {}
var _attack_index: int = 0
var _active_fire: Node2D

func _is_facing_right() -> bool:
    if sprite == null:
        return true

    if default_facing_right:
        return not sprite.flip_h
    return sprite.flip_h

func _get_mouth_offset_local() -> Vector2:
    if use_mouth_pivot_markers:
        var node_path: = mouth_pivot_right_path if _is_facing_right() else mouth_pivot_left_path
        var marker: = get_node_or_null(node_path) as Node2D
        if marker:
            return marker.position
    var sign_x: = 1.0 if _is_facing_right() else -1.0
    return Vector2(mouth_offset_right.x * sign_x, mouth_offset_right.y)

func _ready() -> void :
    super._ready()
    _max_hp = max(float(hp), 1.0)
    _phase = 1

    _play_sfx("roar", SFX_ROAR)

    call_deferred("_attack_loop")

func _physics_process(delta: float) -> void :
    super._physics_process(delta)
    _check_phase_progress()

    if is_instance_valid(_active_fire) and _active_fire.is_inside_tree():
        var dir: = Vector2.RIGHT
        if player:
            dir = global_position.direction_to(player.global_position)

        _active_fire.position = _get_mouth_offset_local()
        _active_fire.call("set_aim", dir)

func _attack_loop() -> void :

    while is_inside_tree():
        if get_tree() == null or get_tree().paused:
            await get_tree().process_frame
            continue
        if _attack_running:
            await get_tree().process_frame
            continue
        _attack_running = true
        await _run_next_attack()
        _attack_running = false
        await get_tree().create_timer(attack_cooldown).timeout

func _check_phase_progress() -> void :
    if not _phase2_entered and hp <= _max_hp * 0.66:
        _enter_phase2()
    if not _phase3_entered and hp <= _max_hp * 0.33:
        _enter_phase3()

func _enter_phase2() -> void :
    _phase2_entered = true
    _phase = 2
    movement_speed *= 1.1
    enemy_damage += 2
    if hitBox:
        hitBox.damage = enemy_damage

func _enter_phase3() -> void :
    _phase3_entered = true
    _phase = 3
    movement_speed *= 1.15
    enemy_damage += 3
    if hitBox:
        hitBox.damage = enemy_damage

func _run_next_attack() -> void :
    var attacks: Array[String] = ["fire"]
    if _phase >= 2:
        attacks.append("claw")
    if _phase >= 3:
        attacks.append("gust")
    if attacks.is_empty():
        return
    _attack_index = _attack_index % attacks.size()
    var attack: = attacks[_attack_index]
    _attack_index += 1
    match attack:
        "fire":
            await _cast_dragonfire()
        "claw":
            await _cast_claw_attack()
        "gust":
            await _cast_wing_gust()

func _cast_dragonfire() -> void :
    _play_sfx("fire", SFX_FIRE)
    var fire: = DragonfireScene.instantiate() as Node2D
    if fire:
        var dir: = Vector2.RIGHT
        if player:
            dir = global_position.direction_to(player.global_position)

        add_child(fire)
        _active_fire = fire
        fire.position = _get_mouth_offset_local()
        fire.call("setup", dir, phase1_damage, phase1_duration)
        await get_tree().create_timer(phase1_duration).timeout
        if is_instance_valid(fire):
            fire.queue_free()
        if _active_fire == fire:
            _active_fire = null

func _cast_claw_attack() -> void :
    _play_sfx("claw", SFX_CLAW)

    var claw: Node = ClawAttackScene.instantiate()
    if claw:
        var dir: = Vector2.RIGHT
        if player:
            dir = global_position.direction_to(player.global_position)

        var spawn_pos: = global_position + dir * 170.0 + Vector2(0, -20)
        claw.global_position = spawn_pos
        claw.setup(phase2_damage, dir)

        if get_parent():
            get_parent().add_child(claw)

        await get_tree().create_timer(0.55).timeout

func _cast_wing_gust() -> void :
    _play_sfx("gust", SFX_GUST)

    var gust: Node = preload("res://Utility/crowd_limit.gd").launch(self,WingGustScene)
    if gust:
        var dir: = Vector2.RIGHT
        if player:
            dir = global_position.direction_to(player.global_position)

        gust.global_position = global_position
        gust.setup(dir, phase3_damage, phase3_max_scale)

        if get_parent():
            get_parent().add_child(gust)

        await get_tree().create_timer(1.6).timeout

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
