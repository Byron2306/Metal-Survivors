extends CanvasLayer




const GLITCH_FRAMES: Array[Texture2D] = [
    preload("res://Textures/code (1).png"), 
    preload("res://Textures/code (2).png"), 
    preload("res://Textures/code (3).png"), 
    preload("res://Textures/code (4).png"), 
    preload("res://Textures/code (5).png"), 
    preload("res://Textures/code (6).png"), 
    preload("res://Textures/code (7).png"), 
    preload("res://Textures/code (8).png"), 
    preload("res://Textures/code (9).png"), 
    preload("res://Textures/code (10).png"), 
    preload("res://Textures/code (11).png"), 
    preload("res://Textures/code (12).png"), 
    preload("res://Textures/code (13).png"), 
    preload("res://Textures/code (14).png"), 
    preload("res://Textures/code (15).png"), 
]

var _disable_duration: float = 5.0
var _started: bool = false
var _life: float = 0.0
const ANIM_DURATION: float = 1.5

var _texture_rect: TextureRect
var _frame_index: int = 0
var _frame_time: float = 0.0
const FRAME_DURATION: float = 0.1

var _sfx_player: AudioStreamPlayer = null
var SFX_GLITCH: AudioStream = preload("res://Audio/SoundEffect/glitch-effect-3-397981.mp3")

func _ready() -> void :
    layer = 100
    _setup_visuals()
    _setup_sound()

func _setup_sound() -> void :
    _sfx_player = AudioStreamPlayer.new()
    _sfx_player.stream = SFX_GLITCH
    add_child(_sfx_player)
    _sfx_player.play()

func _setup_visuals() -> void :
    _texture_rect = TextureRect.new()
    _texture_rect.name = "GlitchTexture"
    add_child(_texture_rect)

    if GLITCH_FRAMES.size() > 0:
        _texture_rect.texture = GLITCH_FRAMES[0]


    _texture_rect.anchor_left = 0.0
    _texture_rect.anchor_top = 0.0
    _texture_rect.anchor_right = 1.0
    _texture_rect.anchor_bottom = 1.0
    _texture_rect.offset_left = 0.0
    _texture_rect.offset_top = 0.0
    _texture_rect.offset_right = 0.0
    _texture_rect.offset_bottom = 0.0
    _texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    _texture_rect.modulate = Color(1.0, 1.0, 1.0, 0.6)

func setup(disable_duration: float) -> void :
    _disable_duration = disable_duration
    _started = true
    _apply_weapon_disable()

func _apply_weapon_disable() -> void :

    var player: = _get_player()
    if player and player.has_method("disable_random_weapon"):
        player.disable_random_weapon(_disable_duration)

func _get_player() -> Node:
    var tree: = get_tree()
    if tree == null:
        return null
    var players: = tree.get_nodes_in_group("player")
    if players.size() > 0:
        return players[0]

    var root: = tree.current_scene
    if root:
        return root.get_node_or_null("Player")
    return null

func _process(delta: float) -> void :
    if not _started:
        return

    _life += delta


    _frame_time += delta
    if _frame_time >= FRAME_DURATION:
        _frame_time = 0.0
        _frame_index = (_frame_index + 1) % GLITCH_FRAMES.size()
        if _texture_rect and GLITCH_FRAMES.size() > 0:
            _texture_rect.texture = GLITCH_FRAMES[_frame_index]


    if _life < 0.3:

        var alpha: float = lerpf(0.0, 0.6, _life / 0.3)
        _texture_rect.modulate = Color(1.0, 1.0, 1.0, alpha)
    elif _life > ANIM_DURATION - 0.3:

        var fade_progress: float = (_life - (ANIM_DURATION - 0.3)) / 0.3
        var alpha: float = lerpf(0.6, 0.0, fade_progress)
        _texture_rect.modulate = Color(1.0, 1.0, 1.0, alpha)

    if _life >= ANIM_DURATION:
        if _sfx_player:
            _sfx_player.stop()
        queue_free()
