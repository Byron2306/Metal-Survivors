extends Node2D

@export var offset: Vector2 = Vector2(0.0, -90.0)
@export var padding_above_sprite: float = 18.0
@export var auto_free_if_no_boss: bool = true

var boss: Node2D = null
var _max_hp: float = 1.0

@onready var name_label: Label = $Name
@onready var back: ColorRect = $Back
@onready var fill: ColorRect = $Back / Fill

const BOSS_NAME_BY_SCENE: Dictionary = {
    "res://Enemy/punk18.tscn": "The Eviction King",
    "res://Enemy/black18.tscn": "The Lich", 
    "res://Enemy/death18.tscn": "Hell Knight", 
    "res://Enemy/enemy18.tscn": "Mosh Blazer", 
    "res://Enemy/power18.tscn": "Black Dragon", 
    "res://Enemy/doom18.tscn": "Flesh Reaper", 
    "res://Enemy/glam18.tscn": "Starmaker", 
    "res://Enemy/folk18.tscn": "Corrupted Ent", 
    "res://Enemy/prog18.tscn": "Great Old One", 
    "res://Enemy/indus18.tscn": "Cyber Seraph", 
    "res://Enemy/nu18.tscn": "Slum King", 
    "res://Enemy/viking18.tscn": "Jörmungandr", 
}

func attach_to_boss(b: Node2D) -> void :
    boss = b
    top_level = true
    z_index = 200
    visible = true
    _process_boss_identity()
    _refresh_max_hp()
    _update_visuals()

func _ready() -> void :
    process_mode = Node.PROCESS_MODE_ALWAYS
    visible = false
    if name_label:
        var font: = load("res://Font/metal lord.otf") as FontFile
        if font:
            name_label.add_theme_font_override("font", font)
            name_label.add_theme_font_size_override("font_size", 18)
            name_label.add_theme_color_override("font_outline_color", Color.BLACK)
            name_label.add_theme_constant_override("outline_size", 4)

func _process(_delta: float) -> void :
    if boss == null or not is_instance_valid(boss):
        if auto_free_if_no_boss:
            queue_free()
        else:
            visible = false
        return
    global_position = _get_anchor_position()
    _update_visuals()

func _get_anchor_position() -> Vector2:
    if boss == null:
        return global_position
    var sprite: = boss.get_node_or_null("Sprite2D") as Sprite2D
    if sprite:
        var rect: Rect2 = sprite.get_rect()
        var top_center_local: = Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y)
        var top_center_global: = sprite.to_global(top_center_local)
        return top_center_global + Vector2(0.0, - abs(padding_above_sprite))
    return boss.global_position + offset

func _process_boss_identity() -> void :
    if name_label == null or boss == null:
        return
    var scene_path: String = boss.scene_file_path
    name_label.text = str(BOSS_NAME_BY_SCENE.get(scene_path, "Boss"))

func _refresh_max_hp() -> void :
    if boss == null:
        return
    var hp_var: Variant = boss.get("hp")
    if typeof(hp_var) != TYPE_NIL:
        _max_hp = max(float(hp_var), 1.0)
    else:
        _max_hp = 1.0

func _update_visuals() -> void :
    if boss == null or back == null or fill == null:
        return
    var hp_var: Variant = boss.get("hp")
    if typeof(hp_var) == TYPE_NIL:
        visible = false
        return
    var hp_val: float = float(hp_var)
    if hp_val > _max_hp:
        _max_hp = hp_val
    var ratio: float = 0.0
    if _max_hp > 0.0:
        ratio = clamp(hp_val / _max_hp, 0.0, 1.0)
    fill.size = Vector2(back.size.x * ratio, back.size.y)
    visible = true
