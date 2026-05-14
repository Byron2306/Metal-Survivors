extends Node2D

const TOP_TEX: Texture2D = preload("res://Textures/GlamBossSheets/spotlight_top_sheet.png")
const BEAM_TEX: Texture2D = preload("res://Textures/GlamBossSheets/spotlight_beam_sheet.png")

const SFX_SPOTLIGHT: AudioStream = preload("res://Audio/SoundEffect/spotlight-91359.mp3")
const SFX_SHINE: AudioStream = preload("res://Audio/SoundEffect/shine-02-355934.mp3")

@export var duration: float = 6.0
@export var ui_offset_pixels: float = 60.0
@export var follow_speed: float = 0.6
@export var base_damage: int = 2
@export var tick_rate: float = 0.25
@export var damage_ramp_per_sec: float = 2.0
@export var spot_size: float = 120.0

@onready var top_sprite: Sprite2D = $TopSprite
@onready var beam_area: Area2D = $Beam
@onready var beam_sprite: Sprite2D = $Beam / BeamSprite
@onready var beam_shape: CollisionShape2D = $Beam / CollisionShape2D

var _t: float = 0.0
var _life: float = 0.0
var _spot_pos: Vector2 = Vector2.ZERO
var _inside: bool = false
var _exposure: float = 0.0
var _tick_accum: float = 0.0

const FPS_TOP: float = 12.0
const FPS_BEAM: float = 12.0

func _ready() -> void :
    top_level = true
    z_index = 220
    if top_sprite:
        top_sprite.texture = TOP_TEX

        pass
    if beam_sprite:
        beam_sprite.texture = BEAM_TEX
    beam_area.collision_layer = 0
    beam_area.collision_mask = 1
    beam_area.body_entered.connect( func(body: Node):
        if body and body.is_in_group("player"):
            _inside = true
    )
    beam_area.body_exited.connect( func(body: Node):
        if body and body.is_in_group("player"):
            _inside = false
    )
    _play_sfx(SFX_SPOTLIGHT)
    _play_sfx(SFX_SHINE)

func _physics_process(delta: float) -> void :
    _t += delta
    _life += delta
    if _life >= max(duration, 0.05):
        queue_free()
        return

    var p: = get_tree().get_first_node_in_group("player") as Node2D
    var vp: = get_viewport()
    var cam: = vp.get_camera_2d() if vp else null
    if p == null or cam == null:
        return

    var view_size: Vector2 = vp.get_visible_rect().size
    var zoom: Vector2 = cam.zoom
    if zoom.x == 0.0:
        zoom.x = 1.0
    if zoom.y == 0.0:
        zoom.y = 1.0
    var center: Vector2 = cam.get_screen_center_position()
    var half: Vector2 = (view_size * 0.5) / zoom
    var top_left: Vector2 = center - half
    var y_top: float = top_left.y + (ui_offset_pixels / zoom.y)


    if top_sprite:
        top_sprite.global_position = Vector2(center.x, y_top)

        var tex_total_w: float = float(TOP_TEX.get_width())
        var frame_w: float = tex_total_w / max(top_sprite.hframes, 1)
        if frame_w > 0.0:
            var desired_w: float = (view_size.x / zoom.x)
            top_sprite.scale = Vector2(desired_w / frame_w, 1.0)
        var total_top: int = max(top_sprite.hframes * top_sprite.vframes, 1)
        top_sprite.frame = int(_t * FPS_TOP) % total_top


    if _t < 0.02:
        _spot_pos = p.global_position
    else:

        _spot_pos = _spot_pos.lerp(p.global_position, clamp(follow_speed * delta, 0.0, 1.0))


    beam_area.global_position = _spot_pos
    if beam_sprite:

        var beam_tex_total_w: float = float(BEAM_TEX.get_width())
        var beam_frame_w: float = beam_tex_total_w / max(beam_sprite.hframes, 1)
        var beam_tex_h: float = float(BEAM_TEX.get_height())
        var scale_x: float = spot_size / beam_frame_w if beam_frame_w > 0.0 else 1.0
        var scale_y: float = spot_size / beam_tex_h if beam_tex_h > 0.0 else 1.0
        beam_sprite.scale = Vector2(scale_x, scale_y)
        var total_beam: int = max(beam_sprite.hframes * beam_sprite.vframes, 1)
        beam_sprite.frame = int(_t * FPS_BEAM) % total_beam

    if beam_shape and beam_shape.shape is RectangleShape2D:
        var rect: = beam_shape.shape as RectangleShape2D

        rect.size = Vector2(spot_size, spot_size)
        beam_shape.position = Vector2.ZERO
        beam_shape.scale = Vector2.ONE


    if _inside:
        _exposure += delta
        _tick_accum += delta
        if _tick_accum >= tick_rate:
            _tick_accum = 0.0
            var dmg: int = base_damage + int(_exposure * damage_ramp_per_sec)
            var player_node: = p as Node
            if player_node and player_node.has_method("_on_hurt_box_hurt"):
                player_node._on_hurt_box_hurt(dmg, Vector2.ZERO, 0)
    else:

        _exposure = max(_exposure - delta * 3.0, 0.0)
        _tick_accum = 0.0

func _play_sfx(stream: AudioStream) -> void :
    if not stream:
        return
    var p: = AudioStreamPlayer2D.new()
    p.stream = stream
    p.volume_db = -6.0
    add_child(p)
    p.finished.connect( func(): p.queue_free())
    p.play()
