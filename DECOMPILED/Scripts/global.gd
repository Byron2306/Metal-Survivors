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

const Profile = preload("res://Career/profile.gd")
var career := Profile.new()
var regular_slot := "Fresh"

func _ready() -> void:
    regular_slot = "Imported" if career.has_legacy() else "Fresh"
    var pref := "user://career_v1/selected"
    if FileAccess.file_exists(pref):
        var chosen := FileAccess.get_file_as_string(pref)
        if chosen == "Fresh" or (chosen=="Imported" and career.has_legacy()):
            regular_slot = chosen
    switch_profile(regular_slot)

var triple_rack := false

func switch_profile(which:String):
    if which not in Profile.SLOTS:
        return
    if not career.data.get("run",{}).is_empty():
        return
    if which=="Sandbox" and not OS.is_debug_build():
        return
    var seed := career.data
    var fresh := Profile.new()
    fresh.load_slot(which,META_UPGRADES,"user://",seed)
    if which!="Sandbox" or career.slot!="Sandbox": triple_rack = false
    career = fresh
    bare_next = false
    tour_stop = -1
    tour_tier = 0
    pending_tier = 0
    garage_page = ""
    garage_focus = 0
    garage_results = false
    free_play = false
    if not career.locked and which!="Sandbox":
        regular_slot = which
        career.write_text("user://career_v1/selected",which)
    sync_wallet()

func sync_wallet():
    gold = int(career.data.gold)
    meta_upgrades = career.data.meta_upgrades.duplicate(true)
    _validate_meta_levels()
    gold_changed.emit(gold)
    meta_upgrades_changed.emit()

func practice():
    if career.host!=null and career.slot!="Sandbox":
        career.transient=true
        career.slot="Sandbox"
        career.data.slot="Sandbox"
        return
    if career.slot=="Sandbox":
        return
    if career.data.run.is_empty():
        switch_profile("Sandbox")
        return
    # Bank legitimate milestones up to the edit, then fork only in memory.
    var snapshot := career.data.duplicate(true)
    career.finish("interrupted")
    career = Profile.new()
    career.slot = "Sandbox"
    career.limits = META_UPGRADES
    career.data = snapshot
    career.data.slot = "Sandbox"
    career.transient = true

func title_return():
    if not career.data.run.is_empty():
        career.finish("quit")
    if career.host!=null:
        career=career.host
        sync_wallet()
        garage_page="encore"
        garage_results=false
    elif career.transient:
        switch_profile(regular_slot)

func add_gold(amount:int) -> void:
    if amount<=0 or career.locked:
        return
    gold += amount
    if not save_progress():
        gold -= amount
        career.data.gold = gold
        return
    gold_changed.emit(gold)

func spend_gold(amount:int) -> bool:
    if amount < 0 or amount > gold or career.locked:
        return false
    gold -= amount
    if not save_progress():
        gold += amount
        career.data.gold = gold
        return false
    gold_changed.emit(gold)
    return true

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
    if gold < cost or career.locked:
        return false
    gold -= cost
    meta_upgrades[id] = level+1
    if not save_progress():
        gold += cost
        meta_upgrades[id] = level
        career.data.gold = gold
        career.data.meta_upgrades = meta_upgrades.duplicate(true)
        return false
    gold_changed.emit(gold)
    meta_upgrades_changed.emit()
    return true

func save_progress() -> bool:
    career.data.gold = gold
    career.data.meta_upgrades = meta_upgrades.duplicate(true)
    return career.save()

func load_progress() -> void:
    if not career.transient and not career.plus and career.host==null and career.data.run.is_empty():
        switch_profile(career.slot)
    else:
        sync_wallet()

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

const GARAGE := "res://Career/garage.tscn"
var tour_stop := -1
var tour_tier := 0
var pending_tier := 0
var bare_next := false
var garage_focus := 0
var garage_page := ""
var free_play := false
var garage_results := false
var garage_music:AudioStream
var garage_position := 0.0

func gig(stage:String,free:bool,tier:=0) -> int:
    if not career.STAGES.has(stage):
        return ERR_INVALID_PARAMETER
    var gate = career.Progress.venues(career.data)[stage]
    if not free and not career.Crew.open(career.data,career.Progress.key(selected_character)):
        return ERR_UNAUTHORIZED
    if free and tier!=0:
        return ERR_UNAUTHORIZED
    if not free and (career.locked or not gate.live or not career.D.allowed(career.data,stage,tier,gate.ready)):
        return ERR_UNAUTHORIZED
    var path := "res://Symphony/hall.tscn" if stage=="hall" else "res://World/"+stage+".tscn"
    if not ResourceLoader.exists(path):
        return ERR_FILE_NOT_FOUND
    if free: bare_next = false
    pending_tier = tier
    free_play = free
    selected_level = path
    garage_page = ""
    garage_focus = 0
    get_tree().paused = false
    var err := get_tree().change_scene_to_file("res://World/loading_screen.tscn")
    if err!=OK:
        pending_tier = 0
    return err

var lost_mix := false
var credits_route := ""
func last_chord(secret:bool) -> int:
    if not career.finale_open(secret) or not career.data.run.is_empty() or not career.Crew.open(career.data,career.Progress.key(selected_character)):
        return ERR_UNAUTHORIZED
    lost_mix = secret
    bare_next = false
    free_play = false
    pending_tier = 0
    garage_page = ""
    garage_focus = 0
    selected_level = "res://Finale/finale.tscn"
    get_tree().paused = false
    return get_tree().change_scene_to_file(selected_level)

func switch_campaign(create:bool):
    var target=career.campaign(create)
    if target==null: return false
    career=target
    sync_wallet()
    garage_page=""
    garage_results=false
    garage_focus=0
    tour_stop=-1
    tour_tier=0
    bare_next=false
    pending_tier=0
    free_play=false
    return true

func encore_start(kind:String):
    var guest=career.Encore.arm(career,kind)
    if guest==null: return ERR_UNAUTHORIZED
    career=guest
    bare_next=false
    var err=OK
    if kind=="setlist":
        var a=career.data.encore
        err=gig(a.queue[int(a.cursor)],false,int(a.tier))
    else:
        err=last_chord(false)
    if err!=OK: career=guest.host
    return err

func return_home(results:=false):
    get_tree().paused = false
    garage_results = results and not career.transient
    title_return()
    get_tree().change_scene_to_file(GARAGE)
