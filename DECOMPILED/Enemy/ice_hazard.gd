extends Area2D

@export var damage: int = 10
@export var lifetime: float = 3.0
@export var align_to_player: bool = false
@export var glow_color: Color = Color(0.6, 0.85, 1.0, 0.55)
@export var glow_scale: float = 1.35
@export var damage_ticks: int = 4
@export var damage_interval: float = 0.35

var _timer_started: bool = false
var _damage_timer: Timer
var _targets: Dictionary = {}

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var glow_anim: AnimatedSprite2D = $Glow
@onready var collision: CollisionShape2D = $CollisionShape2D

func _ready() -> void :
    connect("body_entered", Callable(self, "_on_body_entered"))
    connect("area_entered", Callable(self, "_on_area_entered"))
    connect("body_exited", Callable(self, "_on_body_exited"))
    connect("area_exited", Callable(self, "_on_area_exited"))
    if lifetime > 0.0 and not _timer_started:
        _start_lifetime_timer()
    if anim and anim.sprite_frames:
        anim.play()
    _apply_glow_material()

func setup(frames: Array, damage_value: int, lifetime_value: float, scale_mult: float = 1.0, anim_name: String = "idle") -> void :
    damage = damage_value
    lifetime = lifetime_value
    if scale_mult != 1.0:
        scale = Vector2.ONE * scale_mult
    _set_frames(frames, anim_name)
    if anim and anim.sprite_frames:
        anim.play(anim_name)
    if glow_anim and glow_anim.sprite_frames:
        glow_anim.play(anim_name)
    if lifetime > 0.0 and not _timer_started:
        if is_inside_tree():
            _start_lifetime_timer()
        else:
            call_deferred("_start_lifetime_timer")

func _set_frames(frames: Array, anim_name: String = "idle") -> void :
    if frames.is_empty():
        return
    if anim:
        var sprite_frames: = SpriteFrames.new()
        sprite_frames.add_animation(anim_name)
        sprite_frames.set_animation_speed(anim_name, 10.0)
        for tex in frames:
            if tex:
                sprite_frames.add_frame(anim_name, tex)
        anim.sprite_frames = sprite_frames
        anim.animation = anim_name
    if glow_anim:
        var glow_frames: = SpriteFrames.new()
        glow_frames.add_animation(anim_name)
        glow_frames.set_animation_speed(anim_name, 10.0)
        for tex in frames:
            if tex:
                glow_frames.add_frame(anim_name, tex)
        glow_anim.sprite_frames = glow_frames
        glow_anim.animation = anim_name

func _start_lifetime_timer() -> void :
    if _timer_started:
        return
    if not is_inside_tree():
        call_deferred("_start_lifetime_timer")
        return
    var t: = Timer.new()
    t.wait_time = lifetime
    t.one_shot = true
    t.timeout.connect(queue_free)
    add_child(t)
    t.start()
    _timer_started = true

func _apply_glow_material() -> void :
    if glow_anim == null:
        return
    glow_anim.scale = Vector2.ONE * glow_scale
    var mat: = CanvasItemMaterial.new()
    mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    glow_anim.material = mat
    glow_anim.modulate = glow_color

func _damage_player(target: Node) -> void :
    if target == null:
        return
    var remaining: int = damage
    if _targets.has(target):
        remaining = _targets[target]
    var ticks: int = max(damage_ticks, 1)
    var per_tick: int = max(1, int(ceil(float(damage) / float(ticks))))
    var applied: int = min(per_tick, remaining)
    if target.has_method("_on_hurt_box_hurt"):
        target._on_hurt_box_hurt(applied, Vector2.ZERO, 0)
    remaining -= applied
    if remaining <= 0:
        _targets.erase(target)
    else:
        _targets[target] = remaining
    if _targets.is_empty():
        _stop_damage_timer()
    queue_free()

func _on_body_entered(body: Node) -> void :
    if body == null:
        return
    if body.is_in_group("enemy"):
        return
    if body.is_in_group("player"):
        _add_target(body)

func _on_area_entered(area: Area2D) -> void :
    if area == null:
        return
    if area.is_in_group("enemy"):
        return
    var target: Node = area
    if area.get_parent() and area.get_parent().is_in_group("player"):
        target = area.get_parent()
    if target.is_in_group("player"):
        _add_target(target)

func _on_body_exited(body: Node) -> void :
    if body == null:
        return
    _remove_target(body)

func _on_area_exited(area: Area2D) -> void :
    if area == null:
        return
    var target: Node = area
    if area.get_parent() and area.get_parent().is_in_group("player"):
        target = area.get_parent()
    _remove_target(target)

func _add_target(target: Node) -> void :
    if target == null:
        return
    if not target.is_in_group("player"):
        return
    _targets[target] = damage
    _start_damage_timer()

func _remove_target(target: Node) -> void :
    if target == null:
        return
    if _targets.has(target):
        _targets.erase(target)
    if _targets.is_empty():
        _stop_damage_timer()

func _start_damage_timer() -> void :
    if _damage_timer == null:
        _damage_timer = Timer.new()
        _damage_timer.one_shot = false
        _damage_timer.wait_time = damage_interval
        _damage_timer.timeout.connect(_on_damage_tick)
        add_child(_damage_timer)
    if not is_inside_tree():
        call_deferred("_start_damage_timer")
        return
    if _damage_timer.is_stopped():
        _damage_timer.start()

func _stop_damage_timer() -> void :
    if _damage_timer and not _damage_timer.is_stopped():
        _damage_timer.stop()

func _on_damage_tick() -> void :
    if _targets.is_empty():
        _stop_damage_timer()
        return
    var ticks: int = max(damage_ticks, 1)
    var per_tick: int = max(1, int(ceil(float(damage) / float(ticks))))
    var to_remove: Array = []
    for target in _targets.keys():
        if target == null or not is_instance_valid(target):
            to_remove.append(target)
            continue
        if not target.is_in_group("player"):
            to_remove.append(target)
            continue
        var remaining: int = _targets[target]
        var apply: int = min(per_tick, remaining)
        if target.has_method("_on_hurt_box_hurt"):
            target._on_hurt_box_hurt(apply, Vector2.ZERO, 0)
        remaining -= apply
        if remaining <= 0:
            to_remove.append(target)
        else:
            _targets[target] = remaining
    for t in to_remove:
        _targets.erase(t)
    if _targets.is_empty():
        _stop_damage_timer()
