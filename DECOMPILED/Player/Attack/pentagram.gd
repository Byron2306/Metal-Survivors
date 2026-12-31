extends Area2D


var level: int = 0
var damage: int = 1
var tick_speed: float = 1.0
var aura_size: float = 50.0

@onready var player = get_tree().get_first_node_in_group("player")
@onready var collision_shape = $CollisionShape2D
@onready var sprite = $AnimatedSprite2D
@onready var damage_timer = $DamageTimer
@onready var aura_sprite = $AuraSprite if has_node("AuraSprite") else null

var _aura_time: float = 0.0
var _aura_base_scale: Vector2 = Vector2(1.0, 1.0)
var _aura_active: bool = false

@export var pulse_dark_color: Color = Color(13.771, 0.0, 0.0, 1.0)
@export var pulse_bright_color: Color = Color(18.892, 0.0, 0.0, 1.0)

var enemies_in_range: Array = []

func _ready() -> void :
    preload("res://Utility/base_fx.gd").attach(self, "pentagram")
    if player:
        level = player.pentagram_level
    update_stats()
    damage_timer.wait_time = tick_speed
    damage_timer.start()
    if not is_connected("body_entered", Callable(self, "_on_body_entered")):
        connect("body_entered", Callable(self, "_on_body_entered"))
    if not is_connected("body_exited", Callable(self, "_on_body_exited")):
        connect("body_exited", Callable(self, "_on_body_exited"))


    if not aura_sprite:
        if has_node("AuraSprite"):
            aura_sprite = $AuraSprite
        else:
            aura_sprite = Sprite2D.new()
            aura_sprite.name = "AuraSprite"
            add_child(aura_sprite)
            aura_sprite.z_index = -1
            aura_sprite.centered = true

    var sc = preload("res://Textures/Items/Weapons/soft_circle.png")
    aura_sprite.texture = sc

    aura_sprite.modulate = Color(0.593, 0.0, 0.0, 1.0)
    var add_mat = CanvasItemMaterial.new()
    add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    aura_sprite.material = add_mat

    _aura_base_scale = Vector2(aura_size / 60.0, aura_size / 60.0)
    aura_sprite.scale = _aura_base_scale
    _aura_active = true

    if sprite and not sprite.is_connected("frame_changed", Callable(self, "_on_frame_changed")):
        sprite.connect("frame_changed", Callable(self, "_on_frame_changed"))

    _apply_frame_pulse()

func _physics_process(_delta: float) -> void :
    if player:
        global_position = player.global_position

func _on_damage_timer_timeout() -> void :
    for enemy in enemies_in_range:
        if enemy and enemy.has_method("_on_hurt_box_hurt"):
            var dir = (enemy.global_position - global_position).normalized()
            enemy._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,enemy,damage,"pentagram",false), dir, 0)

func _on_body_entered(body: Node) -> void :
    if body.is_in_group("enemy"):
        enemies_in_range.append(body)

func _on_body_exited(body: Node) -> void :
    if body.is_in_group("enemy"):
        enemies_in_range.erase(body)

func update_stats() -> void :
    match level:
        1:
            damage = 2
            tick_speed = 1.0
            aura_size = 50.0
        2:
            damage = 3
            tick_speed = 1.0
            aura_size = 60.0
        3:
            damage = 4
            tick_speed = 0.6
            aura_size = 70.0
        4:
            damage = 5
            tick_speed = 0.4
            aura_size = 80.0
        _:
            damage = 2
            tick_speed = 1.0
            aura_size = 50.0


    if player:
        damage = int(round(damage * player.damage_multiplier))
        aura_size *= (1.0 + player.spell_size)
        tick_speed /= player.projectile_speed_multiplier

    collision_shape.shape.radius = aura_size
    sprite.scale = Vector2(aura_size / 100.0, aura_size / 100.0)
    damage_timer.wait_time = tick_speed

    if aura_sprite:
        _aura_base_scale = Vector2(aura_size / 50.0, aura_size / 50.0)
        aura_sprite.scale = _aura_base_scale
        _aura_active = true

func _process(delta: float) -> void :
    if _aura_active and aura_sprite and _aura_base_scale:
        _aura_time += delta

        var pulse_freq = 0.7
        var pulse_amp = 0.8
        var aura_scale = 1.2 + (pulse_amp * sin(_aura_time * TAU * pulse_freq))
        aura_sprite.scale = _aura_base_scale * aura_scale
        var base_a = 0.75

        aura_sprite.modulate.a = clamp(base_a * (0.6 + 0.6 * (0.5 + 0.5 * sin(_aura_time * TAU * pulse_freq))), 0.05, 1.0)

    _apply_frame_pulse()

func _on_frame_changed() -> void :
    _apply_frame_pulse()

func _apply_frame_pulse() -> void :
    if not sprite or not sprite.sprite_frames:
        return
    var anim_name = sprite.animation
    var total = sprite.sprite_frames.get_frame_count(anim_name)
    if total <= 0:
        return
    var frame_idx = sprite.frame % total
    var phase = float(frame_idx) / float(total)

    var t = 0.5 * (1.0 - cos(phase * TAU))
    var color = pulse_dark_color.lerp(pulse_bright_color, t)
    sprite.modulate = color
