extends Node2D




@export var level: int = 1
@export var base_duration: float = 4.0
@export var base_growth_rate: float = 1.2
@export var base_radius: float = 60.0
@export var charm_duration: float = 5.0
@export var charm_chance_lvl1: float = 0.22
@export var charm_chance_lvl2: float = 0.32
@export var charm_chance_lvl3: float = 0.42
@export var charm_chance_lvl4: float = 0.55

@onready var megaphone_sprite: Sprite2D = $Megaphone
@onready var anarchy_sprite: Sprite2D = $Anarchy
@onready var aura_area: Area2D = $Aura
@onready var aura_shape: CircleShape2D = ($Aura / CollisionShape2D).shape
@onready var lifetime_timer: Timer = $LifetimeTimer
@onready var player = get_tree().get_first_node_in_group("player")

var _elapsed: float = 0.0
var _growth_scale: float = 0.2
var _charm_chance: float = 0.22
var _charmed_enemies: Array = []
const MIN_CHARM: int = 2
const MAX_CHARM: int = 5

func _ready() -> void :
    if not preload("res://Utility/shot_budget.gd").admit(self, "rebellion"):
        return
    preload("res://Utility/base_fx.gd").attach(self, "rebellion")
    _update_level_stats()
    lifetime_timer.wait_time = base_duration
    lifetime_timer.start()

    var dir_x: = 1.0
    if player and player.last_movement.x < -0.1:
        dir_x = -1.0
    global_position = (player.global_position if player else global_position) + Vector2(28 * dir_x, -10)
    scale.x = dir_x
    anarchy_sprite.z_as_relative = true
    anarchy_sprite.z_index = -1
    _clamp_growth_scale()
    _apply_growth()

var charm_wait := 0.0

func _process(delta: float) -> void :
    _elapsed += delta
    _growth_scale *= pow(1.0 + base_growth_rate, delta)
    _clamp_growth_scale()
    _apply_growth()
    charm_wait -= delta
    if charm_wait <= 0.0:
        charm_wait = 0.10
        _apply_charm_to_overlaps()

func _apply_growth() -> void :
    anarchy_sprite.scale = Vector2(_growth_scale, _growth_scale)
    _update_aura_radius()

func _update_level_stats() -> void :
    match level:
        1:
            _charm_chance = charm_chance_lvl1
            base_growth_rate = 1.2
            base_duration = 4.0
        2:
            _charm_chance = charm_chance_lvl2
            base_growth_rate = 1.35
            base_duration = 4.2
        3:
            _charm_chance = charm_chance_lvl3
            base_growth_rate = 1.5
            base_duration = 4.4
        4:
            _charm_chance = charm_chance_lvl4
            base_growth_rate = 1.65
            base_duration = 4.6

func _update_aura_radius() -> void :
    var radius: = base_radius * _growth_scale
    aura_shape.radius = radius

func _clamp_growth_scale() -> void :
    var max_scale: = _get_max_scale_for_viewport()
    var min_scale: = 0.05
    if max_scale <= 0.0:
        _growth_scale = max(_growth_scale, min_scale)
        return
    _growth_scale = clamp(_growth_scale, min_scale, max_scale)

func _get_max_scale_for_viewport() -> float:
    var viewport_size: = get_viewport_rect().size
    if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
        return -1.0
    var tex: = anarchy_sprite.texture
    if tex == null:
        return -1.0
    var tex_size: = tex.get_size()
    if tex_size.x <= 0.0 or tex_size.y <= 0.0:
        return -1.0
    var parent_scale: = Vector2(abs(scale.x), abs(scale.y))
    if parent_scale.x <= 0.0:
        parent_scale.x = 1.0
    if parent_scale.y <= 0.0:
        parent_scale.y = 1.0
    var max_scale_x: = viewport_size.x / (tex_size.x * parent_scale.x)
    var max_scale_y: = viewport_size.y / (tex_size.y * parent_scale.y)
    var max_scale: float = min(max_scale_x, max_scale_y)
    return max_scale * 0.95

func _apply_charm_to_overlaps() -> void :
    _clean_charmed_list()
    if _charmed_enemies.size() >= MAX_CHARM:
        return
    var overlaps = []
    for body in aura_area.get_overlapping_bodies():
        if body == null:
            continue
        if not body.is_in_group("enemy"):
            continue
        if not body.has_method("_apply_status_effect"):
            continue
        if _charmed_enemies.has(body):
            continue
        overlaps.append(body)

    while overlaps.size() > 0 and _charmed_enemies.size() < MAX_CHARM:
        var target = overlaps.pop_back()
        _target_charm(target)




func _target_charm(body: Node) -> void :
    if body == null:
        return
    if not is_instance_valid(body):
        return
    if not body.is_in_group("enemy"):
        return
    if not body.has_method("_apply_status_effect"):
        return
    body._apply_status_effect("charm", charm_duration, {"damage": body.enemy_damage})
    _charmed_enemies.append(body)

func _clean_charmed_list() -> void :
    var cleaned: Array = []
    for b in _charmed_enemies:
        if b and is_instance_valid(b):
            cleaned.append(b)
    _charmed_enemies = cleaned

func _on_LifetimeTimer_timeout() -> void :
    queue_free()
