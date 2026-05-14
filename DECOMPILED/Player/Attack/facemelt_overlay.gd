extends CanvasLayer

@export var overlay_duration_sec: float = 1.0

@onready var _root: Control = $Root
@onready var _tex: TextureRect = $Root/TextureRect
@onready var _sfx: AudioStreamPlayer = $SFX

var _tween: Tween = null
var _active: bool = false

func trigger(player: Node, level: int) -> void:
    if _active:
        return
    if player == null or not is_instance_valid(player):
        return
    _active = true

    # Visual + sound
    if _tween and is_instance_valid(_tween):
        _tween.kill()
    _tween = create_tween()
    _root.visible = true
    _tex.visible = true
    _tex.modulate = Color(1, 1, 1, 0)
    if _sfx and _sfx.stream:
        _sfx.play()

    _tween.tween_property(_tex, "modulate", Color(1, 1, 1, 1), 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _tween.tween_interval(max(overlay_duration_sec, 0.1))
    _tween.tween_property(_tex, "modulate", Color(1, 1, 1, 0), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
    _tween.tween_callback(func():
        _root.visible = false
        _active = false
    )

    # Gameplay wipe
    _apply_wipe(player, level)

func _apply_wipe(player: Node, level: int) -> void:
    var tree := get_tree()
    if tree == null:
        return

    var luck: float = 0.25
    if player.has_method("get_effective_luck"):
        luck = float(player.call("get_effective_luck"))
    else:
        luck = float(player.get("luck_base")) if ("luck_base" in player) else 0.25

    var chance: float = clampf(0.15 + luck * (0.60 + 0.10 * float(level)), 0.0, 0.95)

    var boss_damage_ratio: float = 0.0
    match level:
        1:
            boss_damage_ratio = 0.0
        2:
            boss_damage_ratio = 0.10
        3:
            boss_damage_ratio = 0.18
        4:
            boss_damage_ratio = 0.26
        _:
            boss_damage_ratio = 0.26

    for enemy in tree.get_nodes_in_group("enemy"):
        if enemy == null or not is_instance_valid(enemy):
            continue
        if _is_boss(enemy):
            if boss_damage_ratio > 0.0 and enemy.has_method("_on_hurt_box_hurt"):
                var hp_val: int = int(enemy.get("hp")) if ("hp" in enemy) else 0
                var dmg := maxi(1, int(round(float(hp_val) * boss_damage_ratio)))
                enemy.call("_on_hurt_box_hurt", dmg, Vector2.ZERO, 0.0, "Facemelt")
            continue

        var drop_xp := randf() < chance
        if enemy.has_method("kill_by_facemelt"):
            enemy.call("kill_by_facemelt", drop_xp)
        elif enemy.has_method("_on_hurt_box_hurt"):
            var hp_val: int = int(enemy.get("hp")) if ("hp" in enemy) else 999999
            enemy.call("_on_hurt_box_hurt", hp_val + 999999, Vector2.ZERO, 0.0, "Facemelt")

func _is_boss(enemy: Node) -> bool:
    if enemy == null:
        return false
    if not ("boss_resource_paths" in enemy):
        return false
    var paths: Variant = enemy.get("boss_resource_paths")
    if paths is Array:
        return enemy.scene_file_path in paths
    return false
