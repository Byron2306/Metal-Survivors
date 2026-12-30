extends Area2D

@export var experience = 1

# The loot parent owns the overflow reference and expires with the stage.
const LIMIT = 80
const Art = preload("res://Objects/soul_art.gd")
var parts: Dictionary = {}
var tier := -1

# Called deferred so physics callbacks cannot add shapes during query flush.
static func deposit(loot, scene: PackedScene, at: Vector2, value: int):
    if not is_instance_valid(loot) or not loot.is_inside_tree() or loot.is_queued_for_deletion():
        return
    var tree = loot.get_tree()
    if tree.get_node_count_in_group("xp_gems") >= LIMIT:
        var bank = loot.get_meta("soul_bank") if loot.has_meta("soul_bank") else null
        if not is_instance_valid(bank) or bank.claimed or not bank.is_in_group("xp_gems"):
            var gems = tree.get_nodes_in_group("xp_gems")
            bank = gems.back()
            loot.set_meta("soul_bank", bank)
        bank.absorb(value)
        return
    var gem = scene.instantiate()
    gem.experience = value
    gem.position = loot.to_local(at) if loot is Node2D else at
    loot.add_child(gem)

func absorb(value: int):
    if parts.is_empty():
        parts[experience] = 1
        paint(3)
    parts[value] = int(parts.get(value, 0)) + 1
    experience += value

func boosted_souls(multiplier: float) -> int:
    if parts.is_empty():
        return ceili(experience * multiplier)
    var total := 0
    for value in parts:
        total += ceili(value * multiplier) * int(parts[value])
    return total

var target = null:
    set(next):
        target = next
        set_physics_process(is_instance_valid(next) and not claimed)
var speed = -1

@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D
@onready var sound = $snd_collected

var claimed := false
var vacuum_speed := 0.0

func vacuum_to(hero: Node2D) -> void:
    if claimed or is_queued_for_deletion():
        return
    target = hero
    # Stagger long trips so large drops don't all hit CollectArea on one tick.
    var duration := 0.65 + float(get_instance_id() % 61) * 0.015
    vacuum_speed = maxf(vacuum_speed, 850.0 + global_position.distance_to(hero.global_position) / duration)

func _ready():
    add_to_group("xp_gems")
    set_physics_process(is_instance_valid(target))
    $Glow.hide()
    paint(0 if experience < 5 else (1 if experience < 25 else 2))

func paint(index: int):
    tier = index
    sprite.texture = Art.fetch(index)
    sprite.modulate = Color.WHITE
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    sprite.scale = Vector2.ONE * float([14,18,22,32][index]) / (sprite.texture.get_width() * scale.x)

func _physics_process(delta):
    if claimed or not is_instance_valid(target):
        return
    if vacuum_speed > 0.0:
        global_position = global_position.move_toward(target.global_position, vacuum_speed * delta)
    else:
        global_position = global_position.move_toward(target.global_position, speed)
        speed += 2 * delta

func collect():
    if claimed:
        return 0
    claimed = true
    remove_from_group("xp_gems")
    remove_from_group("loot")
    set_physics_process(false)
    $Glow.hide()
    sound.play()
    collision.call_deferred("set", "disabled", true)
    sprite.visible = false
    return experience


func _on_snd_collected_finished():
    queue_free()
