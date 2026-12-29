extends CanvasLayer

const BURST = preload("res://Utility/facemelt.gdshader")
const SKULL = preload("res://Textures/Metal/scream.png")
@export var overlay_duration_sec := 0.82
var _active := false

func trigger(player: Node, level: int, visual_only := false) -> void:
    if _active:
        return
    if not is_instance_valid(player) or not player.is_inside_tree():
        queue_free()
        return
    _active = true
    var rank := clampi(level, 1, 4)
    var mat := ShaderMaterial.new()
    mat.shader = BURST
    mat.set_shader_parameter("skull", SKULL if visual_only else preload("res://Textures/Metal/Base/facemelt.png"))
    mat.set_shader_parameter("size", 0.44 + rank * 0.045)
    $Burst.material = mat
    var tween := create_tween()
    tween.tween_method(func(t: float): mat.set_shader_parameter("phase", t), 0.0, 1.0, overlay_duration_sec)
    tween.tween_callback(queue_free)
    if not visual_only:
        _apply_wipe(player, rank)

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
        if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or not enemy is Node2D:
            continue
        if not get_viewport().get_visible_rect().has_point(enemy.get_global_transform_with_canvas().origin):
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
    if enemy.has_meta("case_gate"):
        return true
    if not ("boss_resource_paths" in enemy):
        return false
    var paths: Variant = enemy.get("boss_resource_paths")
    if paths is Array:
        return enemy.scene_file_path in paths
    return false
