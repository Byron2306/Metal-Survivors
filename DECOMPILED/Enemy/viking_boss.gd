extends "res://Enemy/enemy.gd"








const WaterStreamScene: PackedScene = preload("res://Enemy/viking_stream.tscn")
const WaterSplashScene: PackedScene = preload("res://Enemy/viking_splash.tscn")
const TidalWaveScene: PackedScene = preload("res://Enemy/viking_wave.tscn")

const SFX_INTRO: AudioStream = preload("res://Audio/SoundEffect/sea-serpent-roar-deep-with-lion-in-front-455764.mp3")
const SFX_SPRAY: AudioStream = preload("res://Audio/SoundEffect/spray-226141.mp3")
const SFX_SPLASH: AudioStream = preload("res://Audio/SoundEffect/water-splash-2-355957.mp3")
const SFX_WAVE: AudioStream = preload("res://Audio/SoundEffect/ocean-wave-100271.mp3")

@export var attack_interval: float = 3.0


@export var phase1_damage: int = 10
@export var phase1_duration: float = 4.0
@export var phase1_cooldown: float = 3.0


@export var mouth_offset_right: Vector2 = Vector2(60, -20)




@export var use_mouth_pivot_marker: bool = true
@export var mouth_pivot_path: NodePath = NodePath("MouthPivot")


@export var phase2_splash_count: int = 3
@export var phase2_damage: int = 15
@export var phase2_splash_gap: float = 0.3
@export var phase2_cooldown: float = 3.0


@export var phase3_damage: int = 30
@export var phase3_cooldown: float = 3.0

var _max_hp: float = 1.0
var _phase: int = 1
var _attack_running: bool = false
var _phase2_entered: bool = false
var _phase3_entered: bool = false
var _sfx_players: Dictionary = {}
var _attack_index: int = 0
var _active_stream: Node2D = null

func _is_facing_right() -> bool:
    if sprite == null:
        return true
    if default_facing_right:
        return not sprite.flip_h
    return sprite.flip_h

func _get_mouth_offset_local() -> Vector2:

    if use_mouth_pivot_marker:
        var marker: = get_node_or_null(mouth_pivot_path) as Node2D
        if marker:
            var pos: = marker.position


            var is_default_facing: bool = (default_facing_right == _is_facing_right())
            if not is_default_facing:
                pos.x = - pos.x
            return pos

    var sign_x: = 1.0 if _is_facing_right() else -1.0
    return Vector2(mouth_offset_right.x * sign_x, mouth_offset_right.y)

func _ready() -> void :
    super._ready()
    _max_hp = max(float(hp), 1.0)
    _phase = 1
    _play_sfx("intro", SFX_INTRO)
    call_deferred("_attack_loop")

func _physics_process(delta: float) -> void :
    super._physics_process(delta)
    _check_phase_progress()

    if is_instance_valid(_active_stream) and _active_stream.is_inside_tree():
        var dir: = Vector2.RIGHT
        if player:
            dir = global_position.direction_to(player.global_position)
        _active_stream.position = _get_mouth_offset_local()
        if _active_stream.has_method("set_aim"):
            _active_stream.set_aim(dir)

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
    var attacks: Array[String] = ["stream"]
    if _phase >= 2:
        attacks.append("splash")
    if _phase >= 3:
        attacks.append("wave")
    if attacks.is_empty():
        return
    _attack_index = _attack_index % attacks.size()
    var attack: = attacks[_attack_index]
    _attack_index += 1
    match attack:
        "stream":
            await _cast_water_stream()
            await get_tree().create_timer(phase1_cooldown).timeout
        "splash":
            await _cast_water_splash()
            await get_tree().create_timer(phase2_cooldown).timeout
        "wave":
            await _cast_tidal_wave()
            await get_tree().create_timer(phase3_cooldown).timeout




func _cast_water_stream() -> void :
    _play_sfx("spray", SFX_SPRAY)
    var stream: = WaterStreamScene.instantiate() as Node2D
    if stream:
        var dir: = Vector2.RIGHT
        if player:
            dir = global_position.direction_to(player.global_position)
        add_child(stream)
        _active_stream = stream
        stream.position = _get_mouth_offset_local()
        if stream.has_method("setup"):
            stream.setup(dir, phase1_damage, phase1_duration, _is_facing_right())
        await get_tree().create_timer(phase1_duration).timeout
        if is_instance_valid(stream):
            stream.queue_free()
        if _active_stream == stream:
            _active_stream = null




func _cast_water_splash() -> void :
    if not player:
        return
    for i in range(phase2_splash_count):
        _play_sfx("splash", SFX_SPLASH)
        var splash: = WaterSplashScene.instantiate() as Node2D
        if splash:
            var target_pos: Vector2 = _random_target_position()
            splash.global_position = target_pos
            if splash.has_method("setup"):
                splash.setup(phase2_damage)
            if get_parent():
                get_parent().add_child(splash)
        if i < phase2_splash_count - 1:
            await get_tree().create_timer(phase2_splash_gap).timeout

func _random_target_position(radius: float = 200.0) -> Vector2:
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




func _cast_tidal_wave() -> void :
    _play_sfx("wave", SFX_WAVE)
    var wave: = preload("res://Utility/crowd_limit.gd").launch(self,TidalWaveScene) as Node2D
    if wave:

        var viewport: = get_viewport()
        var cam: = viewport.get_camera_2d() if viewport else null
        var cam_pos: Vector2 = cam.global_position if cam else global_position
        var screen_size: Vector2 = viewport.get_visible_rect().size if viewport else Vector2(1920, 1080)


        wave.global_position = Vector2(cam_pos.x - screen_size.x * 0.6, cam_pos.y)
        if wave.has_method("setup"):
            wave.setup(phase3_damage, screen_size.x * 1.5)
        if get_parent():
            get_parent().add_child(wave)

        await get_tree().create_timer(3.0).timeout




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
    var sfx: = _get_sfx_player(key)
    if not sfx.is_inside_tree():
        add_child(sfx)
    sfx.stream = stream
    sfx.play()
