extends Area2D

@export var damage: int = 24
@export var damage_interval: float = 0.1

var _damage_accum: float = 0.0

@onready var anim: AnimationPlayer = $AnimationPlayer

func _ready() -> void :
    monitoring = true
    connect("body_entered", Callable(self, "_on_body_entered"))
    connect("area_entered", Callable(self, "_on_area_entered"))
    _damage_overlaps()
    if anim:
        anim.animation_finished.connect(_on_animation_finished)
        anim.play("explode")
        anim.seek(0.0, true)

func _physics_process(delta: float) -> void :
    _damage_accum += delta
    if _damage_accum >= damage_interval:
        _damage_accum = 0.0
        _damage_overlaps()

func _damage_overlaps() -> void :
    for body in get_overlapping_bodies():
        _damage_player(body)
    for area in get_overlapping_areas():
        var target: Node = area
        if area and area.get_parent() and area.get_parent().is_in_group("player"):
            target = area.get_parent()
        _damage_player(target)

func _damage_player(target: Node) -> void :
    if target and target.has_method("_on_hurt_box_hurt"):
        target._on_hurt_box_hurt(damage, Vector2.ZERO, 0)

func _on_body_entered(body: Node) -> void :
    _damage_player(body)

func _on_area_entered(area: Area2D) -> void :
    var target: Node = area
    if area and area.get_parent() and area.get_parent().is_in_group("player"):
        target = area.get_parent()
    _damage_player(target)

func _on_animation_finished(_anim_name: StringName) -> void :
    queue_free()
