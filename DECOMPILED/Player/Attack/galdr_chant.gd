extends Node2D







signal remove_from_array(node)

@export var level: int = 1
@export var base_duration: float = 3.0
@export var tick_interval: float = 0.5


const RUNE_PATH = "res://Textures/Items/Weapons/"
const FEHU = RUNE_PATH + "fehu.png"
const MANNAZ = RUNE_PATH + "mannaz.png"
const OTHALA = RUNE_PATH + "othala.png"


@export var fehu_texture: Texture2D
@export var mannaz_texture: Texture2D
@export var othala_texture: Texture2D

const SND_EPIPHANY = "res://Audio/SoundEffect/ahhh_epiphany.wav"
const SND_MAGIC_EARTH = "res://Audio/SoundEffect/magic_earth.wav"

@onready var player = get_tree().get_first_node_in_group("player")


const GaldrZoneScene: PackedScene = preload("res://Player/Attack/galdr_zone.tscn")


var rune_cycle: = []
var current_index: int = 0

func _ready() -> void :
    _set_rune_cycle_from_level()

func set_level(new_level: int) -> void :
    level = new_level

    _set_rune_cycle_from_level()

    call_deferred("start_cycle")

func _set_rune_cycle_from_level() -> void :
    rune_cycle.clear()

    rune_cycle.append({"name": "fehu", "texture": fehu_texture, "aura_color": Color(0.3, 1.0, 0.3, 0.95), "effect": "poison", "base_radius": 40.0, "base_damage": 1, "sprite_scale": Vector2(0.6, 0.6)})
    if level >= 2:
        rune_cycle.append({"name": "mannaz", "texture": mannaz_texture, "aura_color": Color(0.4, 0.6, 1.0, 0.95), "effect": "slow", "base_radius": 40.0, "base_damage": 0, "sprite_scale": Vector2(0.9, 0.9)})
    if level >= 3:
        rune_cycle.append({"name": "othala", "texture": othala_texture, "aura_color": Color(1.0, 0.35, 0.35, 0.95), "effect": "burn", "base_radius": 40.0, "base_damage": 1, "sprite_scale": Vector2(0.8, 0.8)})

func start_cycle() -> void :
    if is_queued_for_deletion() or not is_inside_tree():
        return

    _call_next_rune()

func _call_next_rune() -> void :
    if rune_cycle.size() == 0:
        return
    var rune = rune_cycle[current_index]
    _spawn_rune_zone(rune)
    current_index = (current_index + 1) % rune_cycle.size()

func _spawn_rune_zone(rune: Dictionary) -> void :

    var zone = GaldrZoneScene.instantiate() as Area2D
    if not zone:
        return



    var proj_speed_mult = 1.0
    var effect_dur_mult = 1.0
    var size_mult = 1.0
    if player:
        proj_speed_mult = player.projectile_speed_multiplier
        effect_dur_mult = player.effect_duration_multiplier
        var sz = player.spell_size
        if sz:
            size_mult = 1.0 + float(sz)

    var base_radius = rune.get("base_radius", 40.0)
    var radius = base_radius * size_mult



    var base_damage = rune.get("base_damage", 1)
    var damage = base_damage
    if player:
        damage = int(round(base_damage * player.damage_multiplier))


    var tick = tick_interval / proj_speed_mult


    var lifetime = base_duration * effect_dur_mult


    var cam = null
    if player:
        cam = player.get_node_or_null("Camera2D")
    var view_rect = Rect2()
    if cam:
        var vs = get_viewport().get_visible_rect().size
        var zoomed = vs * cam.zoom
        view_rect.position = cam.global_position - zoomed * 0.5
        view_rect.size = zoomed
    else:
        view_rect.position = player.global_position - Vector2(200, 150)
        view_rect.size = Vector2(400, 300)

    zone.global_position = Vector2(view_rect.position.x + randf() * view_rect.size.x, view_rect.position.y + randf() * view_rect.size.y)
    zone.global_position = Vector2(view_rect.position.x + randf() * view_rect.size.x, view_rect.position.y + randf() * view_rect.size.y)


    var circle = zone.get_node_or_null("CollisionShape2D").shape if zone.get_node_or_null("CollisionShape2D") else null
    if circle and circle is CircleShape2D:
        circle.radius = radius


    var spr = zone.get_node_or_null("Sprite2D")
    var tex = null
    if rune.has("texture"):
        var tval = rune.get("texture")
        if tval is Texture2D:
            tex = tval
        elif typeof(tval) == TYPE_STRING:
            tex = load(tval)
    if spr and tex and tex is Texture2D:
        spr.texture = tex


    zone.tick_interval = tick
    zone.lifetime = lifetime
    zone.rune_name = rune.get("name")
    zone.rune_effect = rune.get("effect")
    zone.rune_aura_color = rune.get("aura_color")
    zone.damage = damage
    zone.slow_factor = 0.5

    if rune.has("sprite_scale"):
        zone.override_sprite_scale = rune.get("sprite_scale")


    zone.connect("beat_started", Callable(self, "_on_zone_beat_started"))
    zone.connect("remove_from_array", Callable(self, "_on_zone_removed"))


    var root_scene = get_tree().get_current_scene()
    if root_scene:
        root_scene.add_child(zone)
    else:
        add_child(zone)

func _on_zone_removed(_node) -> void :

    var delay = 0.25
    if player:
        var sc = player.spell_cooldown
        if sc != null:
            delay = max(0.05, delay * (1.0 - float(sc)))
    _rune_delay(delay, start_cycle)


func _on_zone_beat_started(_zone_node) -> void :

    _play_sound(SND_EPIPHANY)
    _rune_delay(0.06, _play_sound.bind(SND_MAGIC_EARTH))

# Keep independent beats and recasts tied to this weapon's lifetime.
func _rune_delay(seconds: float, callback: Callable) -> void:
    if not is_inside_tree() or is_queued_for_deletion():
        return
    var timer = Timer.new()
    timer.one_shot = true
    timer.process_mode = Node.PROCESS_MODE_ALWAYS
    timer.set_meta("rune_delay", true)
    add_child(timer)
    timer.timeout.connect(timer.queue_free, CONNECT_ONE_SHOT)
    timer.timeout.connect(_finish_rune_delay.bind(callback), CONNECT_ONE_SHOT)
    timer.start(seconds)

func _finish_rune_delay(callback: Callable) -> void:
    if is_inside_tree() and not is_queued_for_deletion() and callback.is_valid():
        callback.call()

func _play_sound(path: String) -> void :
    if not path or not FileAccess.file_exists(path):
        return
    var s = ResourceLoader.load(path)
    if not (s and s is AudioStream):

        var sample = AudioStreamWAV.new()
        sample.format = AudioStreamWAV.FORMAT_16_BITS
        sample.stereo = false
        sample.mix_rate = 22050
        var duration_seconds = 0.12
        var num_frames = int(sample.mix_rate * duration_seconds)
        var data = PackedByteArray()
        data.resize(num_frames * 2)
        sample.data = data
        s = sample


    var node_name = "SfxPlayer"
    if path == SND_EPIPHANY:
        node_name = "SfxEpiphany"
    elif path == SND_MAGIC_EARTH:
        node_name = "SfxMagicEarth"

    var player_snd = get_node_or_null(node_name)
    if not player_snd or not (player_snd is AudioStreamPlayer2D):
        return
    player_snd.stream = s
    player_snd.call_deferred("play")

func _exit_tree() -> void :
    emit_signal("remove_from_array", self)
