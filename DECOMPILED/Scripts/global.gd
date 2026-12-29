extends Node

const SAVE_PATH: = "user://meta_progression.save"
const ICON_PATH: = "res://Textures/Items/Upgrades/"

# Level path to load after loading screen
var selected_level: String = ""

var selected_character = "res://Textures/Player/axel_sprite.png"


var valid_characters = [
    "res://Textures/Player/axel_sprite.png", 
    "res://Textures/Player/lucias_sprite.png", 
    "res://Textures/Player/brutus_sprite.png", 
    "res://Textures/Player/aiden_sprite.png", 
    "res://Textures/Player/doug_sprite.png", 
    "res://Textures/Player/jesse_sprite.png", 
    "res://Textures/Player/malcolm_sprite.png", 
    "res://Textures/Player/xavier_sprite.png", 
    "res://Textures/Player/stryker_sprite.png", 
    "res://Textures/Player/kyle_sprite.png", 
    "res://Textures/Player/laurelei_sprite.png", 
    "res://Textures/Player/artie_sprite.png"
]


var gold: int = 0
var meta_upgrades: Dictionary = {}

const META_UPGRADES: = {
    "meta_power": {
        "name": "Power Chord+", 
        "desc": "+5% damage per rank (max +15%)", 
        "icon": "res://Textures/Metal/Base/power_chord.png",
        "max_level": 3, 
        "base_cost": 200, 
        "cost_growth": 125
    }, 
    "meta_vigor": {
        "name": "Backstage Bulk", 
        "desc": "+10 max HP per rank (max +30)", 
        "icon": "res://Textures/Metal/Base/iron_will.png",
        "max_level": 3, 
        "base_cost": 150, 
        "cost_growth": 100
    }, 
    "meta_armor": {
        "name": "Reinforced Jacket", 
        "desc": "+1 armor per rank (max +2)", 
        "icon": "res://Textures/Metal/Base/armor.png",
        "max_level": 2, 
        "base_cost": 250, 
        "cost_growth": 200
    }, 
    "meta_speed": {
        "name": "Tour Cardio", 
        "desc": "+5% move speed per rank (max +15%)", 
        "icon": "res://Textures/Metal/Base/speed.png",
        "max_level": 3, 
        "base_cost": 150, 
        "cost_growth": 100
    }, 
    "meta_pickup": {
        "name": "Roadie Magnet", 
        "desc": "+10 pickup range per rank (max +30)", 
        "icon": "res://Textures/Metal/Base/magnet.png",
        "max_level": 3, 
        "base_cost": 120, 
        "cost_growth": 90
    }, 
    "meta_xp": {
        "name": "Fan Hype", 
        "desc": "+5% XP gain per rank (max +15%)", 
        "icon": "res://Textures/Metal/Base/xp_booster.png",
        "max_level": 3, 
        "base_cost": 180, 
        "cost_growth": 120
    }, 
    "meta_cdr": {
        "name": "Tight Setlist", 
        "desc": "-2% cooldown per rank (max -6%)", 
        "icon": "res://Textures/Metal/Base/scroll.png",
        "max_level": 3, 
        "base_cost": 200, 
        "cost_growth": 120
    },
    "meta_projectile_speed": {
        "name": "Shred Drive+",
        "desc": "+5% projectile speed per rank (max +25%)",
        "icon": "res://Textures/Metal/Base/shred_drive.png",
        "max_level": 5,
        "base_cost": 180,
        "cost_growth": 120
    },
    "meta_area": {
        "name": "Stage Presence",
        "desc": "+5% area per rank (max +10%)",
        "icon": "res://Textures/Metal/Base/tome.png",
        "max_level": 2,
        "base_cost": 220,
        "cost_growth": 160
    },
    "meta_regen": {
        "name": "Second Wind",
        "desc": "+0.2 HP/sec per rank (max +1.0 HP/sec)",
        "icon": "res://Textures/Metal/Base/blood_oath.png",
        "max_level": 5,
        "base_cost": 200,
        "cost_growth": 140
    },
    "meta_luck": {
        "name": "Lucky Break",
        "desc": "+5% luck per rank (max +25%)",
        "icon": "res://Textures/Metal/Base/luck.png",
        "max_level": 5,
        "base_cost": 220,
        "cost_growth": 140
    },
    "meta_crit_damage": {
        "name": "Crit Damage+",
        "desc": "+10% crit damage per rank (max +50%)",
        "icon": "res://Textures/Metal/Base/crit.png",
        "max_level": 5,
        "base_cost": 240,
        "cost_growth": 160
    },
    "meta_gold": {
        "name": "Gold Pickup+",
        "desc": "+10% gold per rank (max +50%)",
        "icon": "res://Textures/Metal/Base/gold.png",
        "max_level": 5,
        "base_cost": 200,
        "cost_growth": 140
    }
}



const CHARACTER_AUDIO: = {
    "res://Textures/Player/axel_sprite.png": {
        "start": ["res://Audio/SoundEffect/axel_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/axel_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/axel_outro.mp3"]
    }, 
    "res://Textures/Player/lucias_sprite.png": {
        "start": ["res://Audio/SoundEffect/lucias_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/lucias_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/lucias_outro.mp3"]
    }, 
    "res://Textures/Player/brutus_sprite.png": {
        "start": ["res://Audio/SoundEffect/brutus_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/brutus_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/brutus_outro.mp3"]
    }, 
    "res://Textures/Player/aiden_sprite.png": {
        "start": ["res://Audio/SoundEffect/aiden_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/aiden_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/aiden_outro.mp3"]
    }, 
    "res://Textures/Player/doug_sprite.png": {
        "start": ["res://Audio/SoundEffect/doug_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/doug_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/doug_outro.mp3"]
    }, 
    "res://Textures/Player/jesse_sprite.png": {
        "start": ["res://Audio/SoundEffect/jesse_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/jesse_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/jesse_outro.mp3"]
    }, 
    "res://Textures/Player/malcolm_sprite.png": {
        "start": ["res://Audio/SoundEffect/malcolm_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/malcolm_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/malcolm_outro.mp3"]
    }, 
    "res://Textures/Player/xavier_sprite.png": {
        "start": ["res://Audio/SoundEffect/xavier_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/xavier_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/xavier_outro.mp3"]
    }, 
    "res://Textures/Player/stryker_sprite.png": {
        "start": ["res://Audio/SoundEffect/stryker_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/stryker_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/stryker_outro.mp3"]
    }, 
    "res://Textures/Player/kyle_sprite.png": {
        "start": ["res://Audio/SoundEffect/kyle_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/kyle_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/kyle_outro.mp3"]
    }, 
    "res://Textures/Player/laurelei_sprite.png": {
        "start": ["res://Audio/SoundEffect/laurelei_start.mp3"], 
        "intro": [
            "res://Audio/SoundEffect/laurelei_intro.mp3", 
            "res://Audio/SoundEffect/laurelei_ intro.mp3", 
            "res://Audio/SoundEffect/laurelie intro1.mp3"
        ], 
        "outro": ["res://Audio/SoundEffect/laurelei_outro.mp3"]
    }, 
    "res://Textures/Player/artie_sprite.png": {
        "start": ["res://Audio/SoundEffect/artie_start.mp3"], 
        "intro": ["res://Audio/SoundEffect/artie_intro.mp3"], 
        "outro": ["res://Audio/SoundEffect/artie_outro.mp3"]
    }
}

signal gold_changed(new_amount: int)
signal meta_upgrades_changed()

func _ready() -> void :
    load_progress()
    gold_changed.emit(gold)
    meta_upgrades_changed.emit()

func add_gold(amount: int) -> void :
    gold += amount
    gold_changed.emit(gold)
    save_progress()

func spend_gold(amount: int) -> bool:
    if gold >= amount:
        gold -= amount
        gold_changed.emit(gold)
        save_progress()
        return true
    return false

func get_meta_level(id: String) -> int:
    return int(meta_upgrades.get(id, 0))

func get_meta_cost(id: String) -> int:
    var data = META_UPGRADES.get(id, null)
    if data == null:
        return 0
    var level = get_meta_level(id)
    var base_cost: int = int(data.get("base_cost", 0))
    var growth: int = int(data.get("cost_growth", 0))
    return base_cost + (level * growth)

func purchase_meta_upgrade(id: String) -> bool:
    var data = META_UPGRADES.get(id, null)
    if data == null:
        return false
    var level = get_meta_level(id)
    var max_level: int = int(data.get("max_level", 0))
    if level >= max_level:
        return false
    var cost = get_meta_cost(id)
    if not spend_gold(cost):
        return false
    meta_upgrades[id] = level + 1
    save_progress()
    meta_upgrades_changed.emit()
    return true

func save_progress() -> void :
    var data = {
        "gold": gold, 
        "meta_upgrades": meta_upgrades
    }
    var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        return
    file.store_string(JSON.stringify(data))

func load_progress() -> void :
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    gold = int(parsed.get("gold", gold))
    meta_upgrades = parsed.get("meta_upgrades", {})
    _validate_meta_levels()

func _validate_meta_levels() -> void :
    var cleaned: Dictionary = {}
    for id in META_UPGRADES.keys():
        var max_level: int = int(META_UPGRADES[id].get("max_level", 0))
        var level: int = int(meta_upgrades.get(id, 0))
        level = clamp(level, 0, max_level)
        if level > 0:
            cleaned[id] = level
    meta_upgrades = cleaned

func get_character_audio(char_path: String, cue: String) -> String:
    if not CHARACTER_AUDIO.has(char_path):
        return ""
    var cue_list = CHARACTER_AUDIO[char_path].get(cue, [])
    if typeof(cue_list) == TYPE_STRING:
        cue_list = [cue_list]
    return _first_existing_path(cue_list)

func _first_existing_path(paths: Array) -> String:
    for p in paths:
        if typeof(p) == TYPE_STRING and ResourceLoader.exists(p):
            return p
    return ""

func _input(event: InputEvent) -> void:
    if not OS.is_debug_build() or not event is InputEventKey or not event.pressed or event.echo or event.keycode != KEY_G:
        return
    var menu := get_tree().current_scene
    if not menu or menu.scene_file_path != "res://TitleScreen/menu.tscn":
        return
    get_viewport().set_input_as_handled()
    add_gold(10000)
    var note := menu.get_node_or_null("GoldCheat") as Label
    if not note:
        note = Label.new()
        note.name = "GoldCheat"
        note.z_index = 100
        note.add_theme_color_override("font_color", Color("ffd65c"))
        note.add_theme_color_override("font_outline_color", Color.BLACK)
        note.add_theme_constant_override("outline_size", 5)
        note.position = Vector2(12, 8)
        menu.add_child(note)
    note.text = "+10,000 GOLD    /    Balance %d" % gold
