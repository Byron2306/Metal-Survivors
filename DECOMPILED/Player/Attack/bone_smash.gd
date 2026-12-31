
extends Area2D

@export var level: int = 1
@export var damage: int = 8
@export var speed: float = 600.0
@export var target_position: Vector2 = Vector2.ZERO
@export var bone_sprite_scale: Vector2 = Vector2(2.4, 2.4)

const BASE_RADIUS: float = 40.0
const BASE_TICK_INTERVAL: float = 0.1
const BASE_DURATION: float = 1.4

@onready var bone_sprite: AnimatedSprite2D = $BoneSprite
@onready var smash_sprite: AnimatedSprite2D = $SmashSprite
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var player = get_tree().get_first_node_in_group("player")

var has_reached_target: bool = false

func _get_player():
    if player and is_instance_valid(player):
        return player
    var p = get_tree().get_first_node_in_group("player")
    player = p
    return p

func _ready():
    if not preload("res://Utility/shot_budget.gd").admit(self, "bone_smash"):
        return
    preload("res://Utility/base_fx.gd").attach(self, "bone_smash")


    var size_multiplier: float = 1.0
    if player:
        size_multiplier = 1.0 + (player.spell_size * 0.3)

    if bone_sprite:
        bone_sprite.scale = bone_sprite.scale * size_multiplier

    if smash_sprite:
        smash_sprite.scale = smash_sprite.scale * size_multiplier

    var circle: = collision_shape.shape as CircleShape2D
    if circle:
        var tex_size = Vector2.ZERO
        if smash_sprite and smash_sprite.sprite_frames:
            var anim_name: String = "smash"
            if not smash_sprite.sprite_frames.has_animation(anim_name):
                var animations = smash_sprite.sprite_frames.get_animation_names()
                if animations.size() > 0:
                    anim_name = animations[0]
            if anim_name != "" and smash_sprite.sprite_frames.get_frame_count(anim_name) > 0:
                var tex = smash_sprite.sprite_frames.get_frame_texture(anim_name, 0)
                if tex:
                    tex_size = tex.get_size()
        if tex_size == Vector2.ZERO:
            circle.radius = BASE_RADIUS * size_multiplier
        else:
            circle.radius = max(tex_size.x, tex_size.y) * 0.5 * abs(smash_sprite.scale.y)

func _physics_process(delta: float) -> void :
    if has_reached_target:
        return

    var p = _get_player()
    var proj_speed_mult: float = 1.0
    if p:
        proj_speed_mult = p.projectile_speed_multiplier


    var direction = Vector2.DOWN
    var move_dist = speed * proj_speed_mult * delta
    var dist_to_target = abs(global_position.y - target_position.y)

    if dist_to_target <= move_dist:

        global_position.y = target_position.y
        bone_sprite.visible = false
        smash_sprite.visible = true
        audio_player.play()
        has_reached_target = true


        var damage_timer = Timer.new()
        damage_timer.wait_time = BASE_TICK_INTERVAL / proj_speed_mult
        damage_timer.one_shot = false
        add_child(damage_timer)
        damage_timer.start()
        damage_timer.connect("timeout", Callable(self, "_on_damage_tick"))



        var effect_mult: float = 1.0
        if p:
            effect_mult = p.effect_duration_multiplier if p.has_method("effect_duration_multiplier") else 1.0
        var stop_timer = get_tree().create_timer(BASE_DURATION * effect_mult)
        stop_timer.connect("timeout", Callable(damage_timer, "stop"))


        damage_timer.connect("timeout", Callable(damage_timer, "queue_free"), CONNECT_ONE_SHOT)


        smash_sprite.connect("animation_finished", Callable(self, "_on_smash_animation_finished"), CONNECT_ONE_SHOT)

        var circle: = collision_shape.shape as CircleShape2D
        if circle:

            smash_sprite.position = Vector2(0, - circle.radius)
            collision_shape.position = smash_sprite.position
        smash_sprite.play("smash")
    else:

        global_position += direction * move_dist

func _on_damage_tick() -> void :
    var initial_strike=soul_first
    soul_first=false

    for body in get_overlapping_bodies():
        if body.is_in_group("enemy") and body.has_method("_on_hurt_box_hurt"):
            body._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,body,damage * player.damage_multiplier,"bone_smash",initial_strike), Vector2.ZERO, 0.0)

func _on_smash_animation_finished() -> void :
    queue_free()

var soul_first=true
