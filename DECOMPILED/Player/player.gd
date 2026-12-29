extends CharacterBody2D

var armor: int = 0




const MAX_ICESPEAR_AMMO: int = 5
const MAX_TORNADO_AMMO: int = 4
const MAX_ICESPIKES_AMMO: int = 3
const MAX_BEER_AMMO: int = 4
const MAX_CORPSE_RAIN_AMMO: int = 6
const MAX_MOSH_AMMO: int = 4
const MAX_JAVELIN_AMMO: int = 4
const MAX_METALSPIKE_AMMO: int = 6
const MAX_TREBLE_AMMO: int = 5
const MAX_BASS_AMMO: int = 5
const MAX_BONE_SMASH_AMMO: int = 4
const MAX_RAZOR_AMMO: int = 6


var movement_speed: float = 60.0


var damage_multiplier: float = 1.0

var xp_multiplier: float = 1.0


var spell_size: float = 0.0
var spell_cooldown: float = 0.0


var additional_attacks: int = 0
var base_grab_radius: float = 0.0

var hp: int = 80
var hollow := false
var silent_run := false
var maxhp: int = 80:
    set(value):
        maxhp = 1 if hollow else value
var last_movement = Vector2.UP
var time = 0
var _cheat_buffer: = ""
var shot_budget := preload("res://Utility/shot_budget.gd").new()
var performer = preload("res://Player/performer.gd").new()


var _fear_active: bool = false
var _fear_token: int = 0
const FEAR_TINT: = Color(0.75, 0.35, 1.0, 1.0)
var _fear_base_sprite_pos: Vector2 = Vector2.ZERO
var _fear_shiver_t: float = 0.0


var _poison_active: bool = false
var _poison_token: int = 0
const POISON_TINT: = Color(0.55, 1.0, 0.55, 1.0)


var _confusion_active: bool = false
var _confusion_token: int = 0
const CONFUSION_TINT: = Color(0.6, 0.4, 0.9, 1.0)


var _weapon_disabled: bool = false
var _disabled_weapon_key: String = ""
var _weapon_disable_token: int = 0

var experience: int = 0
var collected_experience: int = 0
var experience_level: int = 1







var projectile_speed_multiplier: float = 1.0


var effect_duration_multiplier: float = 1.0


var pickup_radius_bonus: float = 0.0


var hp_regen_per_sec: float = 0.0

# Luck and gold systems
var luck_base: float = 0.25  # Base 25% luck
var luck_run_bonus: float = 0.0  # Bonus from pickups during run
var gold_multiplier: float = 1.0  # Gold pickup bonus
var crit_chance: float = 0.1  # Base 10% crit
var crit_damage_multiplier: float = 1.5  # 150% damage on crit

const BONE_SMASH_SCENE: PackedScene = preload("res://Player/Attack/bone_smash.tscn")
const BOMB_BANGER_SCENE: PackedScene = preload("res://Player/Attack/bomb_banger.tscn")
const AXE_EXTRA_DELAY: float = 0.1
const AXE_SPAWN_OFFSET: Vector2 = Vector2(0, -40)

var iceSpear = preload("res://Player/Attack/ice_spear.tscn")
var tornado = preload("res://Player/Attack/tornado.tscn")
var javelin = preload("res://Player/Attack/javelin.tscn")
var metalSpike = preload("res://Player/Attack/metal_spike.tscn")
var mosh_projectile_scene = preload("res://Player/Attack/mosh_projectile.tscn")
var pentagram = preload("res://Player/Attack/pentagram.tscn")
var ice_spikes = preload("res://Player/Attack/ice_spikes.tscn")
@export var beer: PackedScene = preload("res://Player/Attack/beer.tscn")
@export var galdr_chant_scene: PackedScene = preload("res://Player/Attack/galdr_chant.tscn")

@export var razor_pick_scene: PackedScene = preload("res://Player/Attack/razor_pick.tscn")
@export var runeAxe_scene: PackedScene = preload("res://Player/Attack/rune_axe.tscn")
@export var treble_scene: PackedScene = preload("res://Player/Attack/treble.tscn")
@export var bass_scene: PackedScene = preload("res://Player/Attack/bass.tscn")
@export var amp_wave_scene: PackedScene = preload("res://Player/Attack/amp_wave.tscn")
@export var corpse_rain_scene: PackedScene = preload("res://Player/Attack/corpse_rain.tscn")
@export var rebellion_scene: PackedScene = preload("res://Player/Attack/rebellion.tscn")

@export var bomb_banger_scene: PackedScene = preload("res://Player/Attack/bomb_banger.tscn")
@export var bone_smash_scene: PackedScene = preload("res://Player/Attack/bone_smash.tscn")

@onready var BombBangerTimer = get_node_or_null("%BombBangerTimer")
@onready var BombBangerAttackTimer = get_node_or_null("%BombBangerAttackTimer")
@onready var BoneSmashTimer = get_node_or_null("%BoneSmashTimer")
@onready var BoneSmashAttackTimer = get_node_or_null("%BoneSmashAttackTimer")
@onready var iceSpearTimer = get_node("%IceSpearTimer")
@onready var iceSpearAttackTimer = get_node("%IceSpearAttackTimer")
@onready var tornadoTimer = get_node("%TornadoTimer")
@onready var tornadoAttackTimer = get_node("%TornadoAttackTimer")
@onready var javelinBase = get_node("%JavelinBase")
@onready var moshTimer = get_node("%MoshTimer")
@onready var moshAttackTimer = get_node("%MoshAttackTimer")
@onready var pentagramTimer = get_node("%PentagramTimer")
@onready var pentagramAttackTimer = get_node("%PentagramAttackTimer")
@onready var iceSpikesTimer = get_node("%IceSpikesTimer")
@onready var iceSpikesAttackTimer = get_node("%IceSpikesAttackTimer")
@onready var beerTimer = get_node("%BeerTimer")
@onready var beerAttackTimer = get_node("%BeerAttackTimer")
@onready var RazorTimer: Timer = $RazorTimer
@onready var RazorAttackTimer: Timer = $RazorAttackTimer
@onready var RuneAxeTimer: Timer = $RuneAxeTimer
@onready var RuneAxeAttackTimer: Timer = $RuneAxeAttackTimer
@onready var TrebleTimer: Timer = $TrebleTimer
@onready var TrebleAttackTimer: Timer = $TrebleAttackTimer
@onready var BassTimer: Timer = $BassTimer
@onready var BassAttackTimer: Timer = $BassAttackTimer
@onready var AmpWaveTimer: Timer = $AmpWaveTimer
@onready var AmpWaveAttackTimer: Timer = $AmpWaveAttackTimer
@onready var CorpseRainTimer: Timer = $CorpseRainTimer
@onready var CorpseRainAttackTimer: Timer = $CorpseRainAttackTimer
@onready var RebellionTimer: Timer = get_node_or_null("%RebellionTimer")
@onready var RebellionAttackTimer: Timer = get_node_or_null("%RebellionAttackTimer")
@onready var grab_area: Area2D = $GrabArea
@onready var grab_collision: CollisionShape2D = $GrabArea/CollisionShape2D
@onready var camera2d = get_node("Camera2D")


var razor_ammo: int = 0

var collected_upgrades = []
var upgrade_options = []
var projectiles = []
var speed = 0

var runeAxe_level: int = 0
var runeAxe_slices: int = 0
var runeAxe_volley_delay: float = 0.7


var icespear_ammo = 0
var icespear_baseammo = 0
var icespear_attackspeed = 1.5
var icespear_level = 0


var tornado_ammo = 0
var tornado_baseammo = 0
var tornado_attackspeed = 3
var tornado_level = 0


var javelin_ammo = 0
var javelin_level = 0


var metalSpike_ammo = 0
var metalSpike_baseammo = 0
var metalSpike_attackspeed = 2.0
var metalSpike_level = 0
var metalSpike_instances = []
var orbit_radius: float = 50


var mosh_ammo = 0
var mosh_baseammo = 0
var mosh_attackspeed = 2.0
var mosh_level = 0


var pentagram_ammo = 0
var pentagram_baseammo = 0
var pentagram_attackspeed = 1.0
var pentagram_level = 0
var pentagram_instance = null


var iceSpikes_ammo = 0
var iceSpikes_baseammo = 0
var iceSpikes_attackspeed = 3.0
var iceSpikes_level = 0


var beer_ammo = 0
var beer_baseammo = 0
var beer_attackspeed = 2.0
var beer_level = 0

var treble_level: int = 0
var treble_ammo: int = 0
var treble_baseammo: int = 3
var treble_attackspeed: float = 2.0
var treble_damage: int = 2
var treble_speed: float = 150.0

var bass_level: int = 0
var bass_ammo: int = 0
var bass_baseammo: int = 3
var bass_attackspeed: float = 2.0
var bass_damage: int = 2
var bass_speed: float = 150.0

var amp_wave_level: int = 0
var amp_wave_ammo: int = 0
var amp_wave_baseammo: int = 1
var amp_wave_attackspeed: float = 7.0


var rebellion_level: int = 0
var rebellion_ammo: int = 0
var rebellion_baseammo: int = 1
var rebellion_attackspeed: float = 8.0

var corpse_rain_level: int = 0
var corpse_rain_ammo: int = 0
var corpse_rain_baseammo: int = 5
var corpse_rain_attackspeed: float = 2.0
var corpse_rain_damage: int = 2


var galdr_level: int = 0
var galdr_node: Node = null


var bomb_banger_level: int = 0
var bomb_banger_ammo: int = 0
var bomb_banger_baseammo: int = 0
var bomb_banger_attackspeed: float = 3.0


var bone_smash_level: int = 0
var bone_smash_ammo: int = 0
var bone_smash_baseammo: int = 0
var bone_smash_attackspeed: float = 4.0
var bone_smash_damage: int = 8
var bone_smash_speed: float = 600.0


var razor_level: int = 0
var razor_picks_per_volley: int = 0
var razor_volley_delay: float = 0.0

var enemy_close = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var walkTimer: Timer = get_node("%walkTimer")


@onready var expBar = get_node("%ExperienceBar")
@onready var lblLevel = get_node("%lbl_level")
@onready var levelPanel = get_node("%LevelUp")
@onready var upgradeOptions = get_node("%UpgradeOptions")
@onready var itemOptions = preload("res://Utility/item_option.tscn")
@onready var sndLevelUp = get_node("%snd_levelup")
@onready var sndCoinPickup: AudioStream = preload("res://Audio/SoundEffect/coin_2-89099.mp3")
@onready var sndHealthPickup: AudioStream = preload("res://Audio/SoundEffect/mixkit-video-game-health-recharge-2837.wav")
@onready var sndLevelUpOverride: AudioStream = preload("res://Audio/SoundEffect/bt_riff.mp3")
@onready var healthBar = get_node("%HealthBar")
@onready var lblTimer = get_node("%lblTimer")
@onready var collectedWeapons = get_node("%CollectedWeapons")
@onready var collectedUpgrades = get_node("%CollectedUpgrades")
@onready var itemContainer = preload("res://Player/GUI/item_container.tscn")
@onready var deathPanel = get_node("%DeathPanel")
@onready var lblResult = get_node("%lbl_Result")
@onready var sndVictory = get_node("%snd_victory")
@onready var sndLose = get_node("%snd_lose")
var voice_player: AudioStreamPlayer
const PauseMenuScene: = preload("res://Player/GUI/pause_menu.tscn")
var pause_menu: Control = null
const DebugMenuScene: = preload("res://Player/GUI/debug_menu.tscn")
var debug_menu: Control = null
var editor_layer: CanvasLayer
var editor_button: Button
var run_editor = preload("res://Player/GUI/run_editor.gd").new()
var debug_god_mode: bool = false

# Testing helpers
var TestPickupScene: PackedScene = preload("res://Objects/special_pickup.tscn")
var _debug_stats_label: Label = null

# Facemelt weapon integration — use overlay scene directly to avoid parsing issues
@export var facemelt_scene: PackedScene = preload("res://Utility/facemelt_overlay.tscn")
var facemelt_level: int = 0
var facemelt_ammo: int = 0
var facemelt_baseammo: int = 0
var facemelt_attackspeed: float = 60.0
@onready var FacemeltTimer: Timer = get_node_or_null("%FacemeltTimer")
@onready var FacemeltAttackTimer: Timer = get_node_or_null("%FacemeltAttackTimer")

# Debug: confirm selected character and processing state
func _debug_player_ready_state() -> void:
    print("player._ready: Global.selected_character=", typeof(Global) != TYPE_NIL and Global.selected_character or "<no-global>")
    print("player._ready: in_group('player')=", is_in_group("player"))
    print("player._ready: processing=", is_processing(), " physics_processing=", is_physics_processing())

var _debug_seq: = ["CTRL", "M", "S"]
var _debug_seq_index: int = 0
var _debug_seq_timer: float = 0.0
const DEBUG_SEQ_TIMEOUT: = 2.5

var gui_node: Node = null



const RazorPickScene = preload("res://Player/Attack/razor_pick.tscn")

signal playerdeath


var guitars
var ascensions = preload("res://Ascension/combat.gd").new()
var cases = preload("res://Ascension/cases.gd").new()

func retire_weapon(base: String) -> void:
    var key: String = preload("res://Ascension/catalog.gd").KEYS.get(base,base)
    _stop_weapon_timer(key)
    set(key+"_level",0)
    match base:
        "facemelt":
            FacemeltTimer.stop()
            FacemeltAttackTimer.stop()
            facemelt_ammo = 0
        "pentagram":
            if is_instance_valid(pentagram_instance):
                pentagram_instance.queue_free()
                pentagram_instance = null
        "javelin":
            for horn in javelinBase.get_children():
                horn.queue_free()
        "metalSpike":
            for spike in metalSpike_instances:
                if is_instance_valid(spike):
                    spike.queue_free()
            metalSpike_instances.clear()
        "ampwave":
            AmpWaveAttackTimer.stop()

func _ready() -> void :
    var route := Global.selected_level.get_file().get_basename()
    if get_tree().current_scene:
        var actual := get_tree().current_scene.scene_file_path.get_file().get_basename()
        if Global.career.STAGES.has(actual):
            route = actual
    var difficulty := 0 if Global.free_play else Global.pending_tier
    Global.pending_tier = 0
    var bare := Global.bare_next and not Global.free_play
    Global.bare_next = false
    var member := Global.career.Progress.key(str(Global.selected_character))
    if not Global.free_play and not Global.career.Crew.open(Global.career.data,member):
        Global.return_home.call_deferred()
        return
    if not Global.career.begin(route,str(Global.selected_character).get_file(),Global.free_play,difficulty,bare) and Global.career.data.run.is_empty():
        Global.return_home.call_deferred()
        return
    add_child(preload("res://Career/pass.gd").new())
    _mount_run_editor()
    ascensions.name = "Ascensions"
    add_child(ascensions)
    add_child(cases)
    guitars = preload("res://Guitars/rig.gd").new()
    add_child(guitars)
    if FacemeltTimer:
        FacemeltTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
    var shape: = grab_collision.shape as CircleShape2D
    if shape:
        base_grab_radius = shape.radius
    _apply_meta_upgrades()
    _update_pickup_radius()
    if healthBar:
        healthBar.max_value = maxhp
        healthBar.value = hp
    voice_player = AudioStreamPlayer.new()
    add_child(voice_player)

    process_mode = Node.PROCESS_MODE_ALWAYS
    gui_node = get_node_or_null("GUILayer/GUI")
    if gui_node and pause_menu == null:
        pause_menu = PauseMenuScene.instantiate()
        # Add the pause menu deferred to avoid instantiation-order warnings
        gui_node.call_deferred("add_child", pause_menu)
        # Finish setup deferred after the node is added to the scene tree
        call_deferred("_finish_pause_menu_setup", pause_menu)
        # Debug label disabled for production builds

    # Print debug status to help diagnose selected-character / movement issues
    call_deferred("_debug_player_ready_state")
    # Quick input sanity check (one-shot) to diagnose why movement may be disabled
    call_deferred("_debug_check_input_state")

func _debug_check_input_state() -> void:
    print("player._debug_check_input_state: ui_up=", Input.is_action_pressed("ui_up"), " ui_down=", Input.is_action_pressed("ui_down"), " ui_left=", Input.is_action_pressed("ui_left"), " ui_right=", Input.is_action_pressed("ui_right"))
    # Also, report whether the tree is paused
    print("player._debug_check_input_state: tree.paused=", get_tree().paused)

func _finish_pause_menu_setup(pm: Node) -> void:
    if not pm:
        print("_finish_pause_menu_setup: pm is null")
        return
    print("_finish_pause_menu_setup: pm=", pm, " parent=", pm.get_parent())
    print("_finish_pause_menu_setup: children=", pm.get_child_count())
    if pm.has_node("MainContainer"):
        print("_finish_pause_menu_setup: MainContainer exists")
    else:
        print("_finish_pause_menu_setup: MainContainer MISSING")
    if pm.has_signal("resume_requested"):
        pm.resume_requested.connect(_on_pause_resume)
    if pm.has_signal("quit_requested"):
        pm.quit_requested.connect(_on_pause_quit)

    if iceSpearTimer:

        iceSpearTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        iceSpearTimer.wait_time = icespear_attackspeed
        iceSpearTimer.stop()
    if iceSpearAttackTimer:
        iceSpearAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        iceSpearAttackTimer.wait_time = 0.075
        iceSpearAttackTimer.stop()
    if tornadoTimer:
        tornadoTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        tornadoTimer.wait_time = tornado_attackspeed
        tornadoTimer.stop()
    if tornadoAttackTimer:
        tornadoAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        tornadoAttackTimer.wait_time = 0.2
        tornadoAttackTimer.stop()
    if moshTimer:
        moshTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        moshTimer.wait_time = mosh_attackspeed
        moshTimer.stop()
    if moshAttackTimer:
        moshAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        moshAttackTimer.wait_time = mosh_attackspeed
        moshAttackTimer.stop()
    if pentagramTimer:
        pentagramTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        pentagramTimer.wait_time = pentagram_attackspeed
        pentagramTimer.stop()
    if pentagramAttackTimer:
        pentagramAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        pentagramAttackTimer.wait_time = pentagram_attackspeed
        pentagramAttackTimer.stop()
    if iceSpikesTimer:
        iceSpikesTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        iceSpikesTimer.wait_time = iceSpikes_attackspeed
        iceSpikesTimer.stop()
    if iceSpikesAttackTimer:
        iceSpikesAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        iceSpikesAttackTimer.wait_time = 0.1
        iceSpikesAttackTimer.stop()
    if beerTimer:
        beerTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        beerTimer.wait_time = beer_attackspeed
        beerTimer.stop()
    if beerAttackTimer:
        beerAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        beerAttackTimer.wait_time = 0.1
        beerAttackTimer.stop()
    if RazorTimer:
        RazorTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        RazorTimer.wait_time = 1.0
        RazorTimer.stop()
    if RazorAttackTimer:
        RazorAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        RazorAttackTimer.wait_time = 0.1
        RazorAttackTimer.stop()
    if RuneAxeTimer:
        RuneAxeTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        RuneAxeTimer.wait_time = 1.5
        RuneAxeTimer.stop()
    if RuneAxeAttackTimer:
        RuneAxeAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        RuneAxeAttackTimer.wait_time = runeAxe_volley_delay
        RuneAxeAttackTimer.stop()
    if TrebleTimer:
        TrebleTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        TrebleTimer.wait_time = treble_attackspeed
        TrebleTimer.stop()

    else:
        push_error("TrebleTimer is null in _ready!")
    if TrebleAttackTimer:
        TrebleAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        TrebleAttackTimer.wait_time = 0.1
        TrebleAttackTimer.stop()

    else:
        push_error("TrebleAttackTimer is null in _ready!")
    if BassTimer:
        BassTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        BassTimer.wait_time = bass_attackspeed
        BassTimer.stop()

    else:
        push_error("BassTimer is null in _ready!")
    if BassAttackTimer:
        BassAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        BassAttackTimer.wait_time = 0.1
        BassAttackTimer.stop()

    else:
        push_error("BassAttackTimer is null in _ready!")
    if AmpWaveTimer:
        AmpWaveTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        AmpWaveTimer.wait_time = amp_wave_attackspeed
        AmpWaveTimer.stop()
    if AmpWaveAttackTimer:
        AmpWaveAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        AmpWaveAttackTimer.wait_time = 0.1
        AmpWaveAttackTimer.stop()
    if RebellionTimer:
        RebellionTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        RebellionTimer.wait_time = rebellion_attackspeed
        RebellionTimer.stop()
    if RebellionAttackTimer:
        RebellionAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        RebellionAttackTimer.wait_time = 0.1
        RebellionAttackTimer.stop()
    if CorpseRainTimer:

        CorpseRainTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        CorpseRainTimer.wait_time = corpse_rain_attackspeed
        CorpseRainTimer.stop()

    else:
        push_error("CorpseRainTimer is null in _ready!")
    if CorpseRainAttackTimer:

        CorpseRainAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
        CorpseRainAttackTimer.wait_time = 0.1
        CorpseRainAttackTimer.stop()

    else:
        push_error("CorpseRainAttackTimer is null in _ready!")

    BombBangerTimer = _ensure_timer(BombBangerTimer, "BombBangerTimer", bomb_banger_attackspeed, Callable(self, "_on_bomb_banger_timer_timeout"))
    BombBangerAttackTimer = _ensure_timer(BombBangerAttackTimer, "BombBangerAttackTimer", 0.08, Callable(self, "_on_bomb_banger_attack_timer_timeout"))
    BombBangerTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
    BombBangerAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
    BombBangerTimer.stop()
    BombBangerAttackTimer.stop()

    BoneSmashTimer = _ensure_timer(BoneSmashTimer, "BoneSmashTimer", bone_smash_attackspeed, Callable(self, "_on_bone_smash_timer_timeout"))
    BoneSmashAttackTimer = _ensure_timer(BoneSmashAttackTimer, "BoneSmashAttackTimer", 0.1, Callable(self, "_on_bone_smash_attack_timer_timeout"))
    BoneSmashTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
    BoneSmashAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
    BoneSmashTimer.stop()
    BoneSmashAttackTimer.stop()


    if levelPanel:
        var _cms = Vector2(620, 0)
        if levelPanel.has_method("get_custom_minimum_size"):
            _cms = levelPanel.get_custom_minimum_size()

        levelPanel.custom_minimum_size = Vector2(620, _cms.y)

        levelPanel.anchor_right = levelPanel.anchor_left
        levelPanel.anchor_bottom = levelPanel.anchor_top


    performer.setup(sprite, str(Global.selected_character))
    var bare:bool = Global.career.data.run.get("bare",false)
    var member := Global.career.Progress.key(str(Global.selected_character))
    if member not in Global.career.Progress.BAND: member = "axel"
    var crew = Global.career.Crew
    var kit = crew.kit(Global.career.data,member)
    var member_index = Global.career.Progress.BAND.find(member)
    crew.dress(sprite,member,kit.look)
    opening = (crew.ALT if kit.alt and not bare else crew.STOCK)[member_index]
    opening_waits = true
    if not bare:
        crew.traits(self,member,kit.level)
    _apply_character_attributes()

    var enemies = get_tree().get_nodes_in_group("enemy")
    for enemy in enemies:
        if enemy.has_signal("boss_defeated") and not enemy.boss_defeated.is_connected(_on_boss_defeated):
            enemy.boss_defeated.connect(_on_boss_defeated)


    var spawner = get_tree().get_first_node_in_group("enemy_spawner")
    if spawner:
        spawner.changetime.connect(_on_spawner_changetime)
    else:
        push_error("Enemy spawner not found in 'enemy_spawner' group!")


    attack()

    _play_voice("intro")

    set_expbar(experience, calculate_experiencecap())
    if healthBar: healthBar.value = hp


    var gui_node_gold = get_node_or_null("GUILayer/GUI")
    var gold_ui = get_node_or_null("GUILayer/GUI/GoldCounterUI")
    if gold_ui:
        if gold_ui.has_method("_update_display"):
            gold_ui._update_display(Global.gold)
    else:
        if gui_node_gold:
            var gold_ui_scene = preload("res://Objects/gold_counter_ui.tscn")
            var new_ui = gold_ui_scene.instantiate()
            new_ui.name = "GoldCounterUI"
            gui_node_gold.add_child(new_ui)



    var local_dup = get_node_or_null("GoldCounterUI")
    if local_dup and local_dup.get_parent() == self:
        if gui_node:
            remove_child(local_dup)
            gui_node.add_child(local_dup)
            local_dup.name = "GoldCounterUI"
        else:

            local_dup.queue_free()

    if deathPanel:
        deathPanel.z_index = 10
    else:
        push_error("DeathPanel not found!")


    var timer = Timer.new()
    timer.wait_time = 1.0
    timer.autostart = true
    timer.connect("timeout", _check_boss_signal)
    add_child(timer)

func _apply_meta_upgrades() -> void :
    if Global.career.data.run.get("bare",false):
        hp = maxhp
        return
    if typeof(Global) == TYPE_NIL:
        return
    var level: = Global.get_meta_level("meta_power")
    damage_multiplier += 0.05 * level
    level = Global.get_meta_level("meta_vigor")
    maxhp += 10 * level
    hp = maxhp
    level = Global.get_meta_level("meta_armor")
    armor += level
    level = Global.get_meta_level("meta_speed")
    movement_speed *= 1.0 + (0.05 * level)
    level = Global.get_meta_level("meta_pickup")
    pickup_radius_bonus += 10.0 * level
    level = Global.get_meta_level("meta_xp")
    xp_multiplier += 0.05 * level
    level = Global.get_meta_level("meta_cdr")
    spell_cooldown += 0.02 * level
    # New meta upgrades
    level = Global.get_meta_level("meta_projectile_speed")
    projectile_speed_multiplier += 0.05 * level
    level = Global.get_meta_level("meta_area")
    spell_size += 0.05 * level
    level = Global.get_meta_level("meta_regen")
    hp_regen_per_sec += 0.2 * level
    level = Global.get_meta_level("meta_luck")
    luck_base += 0.05 * level
    level = Global.get_meta_level("meta_crit_damage")
    crit_damage_multiplier += 0.1 * level
    level = Global.get_meta_level("meta_gold")
    gold_multiplier += 0.1 * level


func _apply_character_attributes() -> void:
    if typeof(Global) == TYPE_NIL:
        return
    var char_path: String = Global.selected_character
    if not char_path or char_path == "":
        return

    # Default no-change base (values are additive/multiplicative where noted)
    match char_path:
        "res://Textures/Player/axel_sprite.png":
            # +15% attack speed, +10% movement speed, -15% max HP
            spell_cooldown += 0.15
            movement_speed *= 1.10
            maxhp = int(maxhp * 0.85)
            hp = min(hp, maxhp)
        "res://Textures/Player/lucias_sprite.png":
            # +20% spell area, +15% effect duration, -10% movement speed
            spell_size += 0.20
            effect_duration_multiplier += 0.15
            movement_speed *= 0.90
        "res://Textures/Player/brutus_sprite.png":
            # +25% damage, -10% movement speed, -10% pickup radius
            damage_multiplier += 0.25
            movement_speed *= 0.90
            pickup_radius_bonus = max(0.0, pickup_radius_bonus - 0.10)
        "res://Textures/Player/aiden_sprite.png":
            # +20% XP gain, +10% movement speed, -15% damage
            xp_multiplier += 0.20
            movement_speed *= 1.10
            damage_multiplier = max(0.0, damage_multiplier - 0.15)
        "res://Textures/Player/doug_sprite.png":
            # +20% damage, +15% max HP, -25% attack speed
            damage_multiplier += 0.20
            maxhp += int(maxhp * 0.15)
            hp = min(hp, maxhp)
            spell_cooldown = max(0.0, spell_cooldown - 0.25)
        "res://Textures/Player/jesse_sprite.png":
            # +30% pickup radius, +10% movement speed, -20% armor
            pickup_radius_bonus += 0.30
            movement_speed *= 1.10
            armor = max(0, armor - int(armor * 0.20))
        "res://Textures/Player/malcolm_sprite.png":
            # +50% HP regen, +10% effect duration, -10% damage
            hp_regen_per_sec += hp_regen_per_sec * 0.50
            effect_duration_multiplier += 0.10
            damage_multiplier = max(0.0, damage_multiplier - 0.10)
        "res://Textures/Player/xavier_sprite.png":
            # +25% spell area, +15% effect duration, -15% attack speed
            spell_size += 0.25
            effect_duration_multiplier += 0.15
            spell_cooldown = max(0.0, spell_cooldown - 0.15)
        "res://Textures/Player/stryker_sprite.png":
            # +3 armor, +10% damage, -15% movement speed
            armor += 3
            damage_multiplier += 0.10
            movement_speed *= 0.85
        "res://Textures/Player/laurelei_sprite.png":
            # +20% movement speed, +10% damage, -20% HP regen, -10% max HP
            movement_speed *= 1.20
            damage_multiplier += 0.10
            hp_regen_per_sec = max(0.0, hp_regen_per_sec - 0.20)
            maxhp = max(1, int(maxhp * 0.90))
            hp = min(hp, maxhp)
        "res://Textures/Player/kyle_sprite.png":
            # +25% gold bonus, +15% pickup radius, -15% XP gain
            gold_multiplier += 0.25
            pickup_radius_bonus += 0.15
            xp_multiplier = max(0.0, xp_multiplier - 0.15)
        "res://Textures/Player/artie_sprite.png":
            # +20% attack speed, +10% movement speed, -20% spell area, -10% damage
            spell_cooldown += 0.20
            movement_speed *= 1.10
            spell_size = max(0.0, spell_size - 0.20)
            damage_multiplier = max(0.0, damage_multiplier - 0.10)
        _:
            # No extra adjustments for unknown/other characters
            pass

    # Recompute any dependent derived values
    if healthBar:
        healthBar.max_value = maxhp
        healthBar.value = hp
    _update_pickup_radius()

# Luck and stat getter methods for pause menu and pickups
func add_run_luck(bonus: float) -> void:
    var _before := luck_run_bonus
    luck_run_bonus = clampf(luck_run_bonus + bonus, 0.0, 1.0)
    print("player.add_run_luck: +", bonus, " -> ", _before, " to ", luck_run_bonus)

func get_effective_luck() -> float:
    return clampf(luck_base + luck_run_bonus, 0.0, 1.0)

func get_effective_crit_chance() -> float:
    return clampf(crit_chance, 0.0, 1.0)

func get_effective_crit_damage_multiplier() -> float:
    return crit_damage_multiplier

func _play_voice(cue: String) -> void :
    if typeof(Global) == TYPE_NIL:
        return
    var char_path: String = Global.selected_character
    if char_path == "":
        return
    var stream_path: = Global.get_character_audio(char_path, cue)
    if stream_path == "":
        return
    var stream = load(stream_path)
    if not stream:
        return
    if voice_player == null:
        voice_player = AudioStreamPlayer.new()
        add_child(voice_player)
    voice_player.stream = stream
    voice_player.play()

func _input(event):
    if guitars and guitars.menu.opened:
        return
    if debug_menu and debug_menu.visible:
        return
    if cases.opened:
        return
    # Handle pause toggle for both keyboard and controller buttons mapped to ui_cancel
    if event.is_action_pressed("ui_cancel"):
        _toggle_pause_menu()

    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode in [KEY_P,KEY_T,KEY_B] or (OS.is_debug_build() and event.keycode in [KEY_O,KEY_F]):
            Global.practice()
        if OS.is_debug_build() and event.keycode == KEY_O and not get_tree().paused:
            if event.shift_pressed:
                debug_add_full_upgrade("facemelt","weapon")
                debug_add_full_upgrade("pentagram","weapon")
                debug_add_full_upgrade("blood_oath","upgrade")
            cases.drop(global_position)
            return
        # Debug spawn: press P to create a test special pickup at player position
        if event.keycode == KEY_P:
            _spawn_test_pickup()

        # Debug mapping for secret sequence
        var step := _map_debug_key(event)
        if step != "":
            _advance_debug_sequence(step)

        # Spawn enemies/debug time
        if event.keycode == KEY_T:
            var spawner = get_tree().get_first_node_in_group("enemy_spawner")
            if spawner and not spawner.boss_spawned:
                spawner.timer.stop()
                spawner.time = 1179
                spawner._on_timer_timeout()
                change_time(spawner.time)

        # Beer debug / upgrade shortcut
        if beer_level > 0 and event.keycode == KEY_B:
            beer_baseammo += 1
            for node in get_tree().get_nodes_in_group("beer"):
                if node.has_method("increase_damage"):
                    node.increase_damage(100)
            var beer_scene = beer.instantiate()
            if beer_scene.has_method("increase_damage"):
                beer_scene.increase_damage(100)
        elif event.keycode == KEY_B:
            upgrade_character("beer1")

        if OS.is_debug_build() and event.keycode == KEY_F and not event.echo:
            _cast_facemelt()

        # Cheat buffer using typed keys (letters/digits)
        var code: int = int(event.unicode)
        if code > 0:
            var ch := char(code)
            var is_letter: bool = (code >= 65 and code <= 90) or (code >= 97 and code <= 122)
            var is_digit: bool = (code >= 48 and code <= 57)
            if is_letter:
                _cheat_buffer += ch.to_upper()
            elif is_digit:
                _cheat_buffer += ch
            if _cheat_buffer.length() > 32:
                _cheat_buffer = _cheat_buffer.right(32)
            if _cheat_buffer.ends_with("METALRULES"):
                _cheat_buffer = ""
                _activate_skip_cheat()

func _spawn_test_pickup() -> void:
    if not is_instance_valid(self):
        return
    var pickup = TestPickupScene.instantiate()
    if pickup:
        pickup.global_position = global_position + Vector2(0, -24)
        # spawn as a luck pickup for testing
        if "pickup_kind" in pickup:
            pickup.pickup_kind = 2 # Kind.LUCK
        get_parent().add_child(pickup)
        print("player: spawned test pickup at", pickup.global_position)


func _activate_skip_cheat() -> void :
    Global.practice()

    var target_time: = 1170
    var spawner = get_tree().get_first_node_in_group("enemy_spawner")
    if spawner:
        spawner.time = target_time
        spawner.emit_signal("changetime", spawner.time)
        change_time(spawner.time)
    else:
        time = target_time
        change_time(time)
    _max_starting_weapon()


var opening := []
var opening_waits := false
func begin_set(vow:bool):
    if not opening_waits: return
    opening_waits = false
    silent_run = vow
    if vow:
        opening = []
    else:
        for item in opening: upgrade_character(item)

func _max_starting_weapon() -> void:
    var chosen = opening.duplicate()
    if "rebellion1" in chosen and "javelin1" in chosen:
        chosen.append("facemelt1")
    for weapon in chosen:
        for rank in range(1,5):
            upgrade_character(weapon.trim_suffix("1")+str(rank))


func _check_boss_signal():
    if time >= 1180:
        var enemies = get_tree().get_nodes_in_group("enemy")
        for enemy in enemies:
            if enemy.scene_file_path in [
                "res://Enemy/death18.tscn", 
                "res://Enemy/black18.tscn", 
                "res://Enemy/enemy18.tscn", 
                "res://Enemy/power18.tscn", 
                "res://Enemy/punk18.tscn"
            ] and enemy.has_signal("boss_defeated") and not enemy.boss_defeated.is_connected(_on_boss_defeated):
                enemy.boss_defeated.connect(_on_boss_defeated)



func _physics_process(delta):
    _update_debug_seq_timer(delta)
    if get_tree().paused:
        return
    if Global.career.mode=="setlist" and hp>0 and not Global.career.data.run.is_empty():
        Global.career.live_seconds+=delta
    shot_budget.advance(delta, get_viewport())
    var start_position := global_position
    movement()
    performer.advance(global_position - start_position, delta, _fear_active)
    _update_fear_shiver(delta)
    if camera2d:
        camera2d.global_position = Vector2(320,180) if Global.selected_level=="res://Finale/finale.tscn" else global_position
    _regenerate(delta)

var regen_fraction := 0.0
func _regenerate(delta:float):
    if hp<=0 or hp>=maxhp:
        regen_fraction = 0.0
    elif hp_regen_per_sec>0.0:
        regen_fraction += hp_regen_per_sec*delta
        var points := floori(regen_fraction)
        if points>0:
            hp = mini(hp+points,maxhp)
            regen_fraction -= points
            if healthBar: healthBar.value = hp



func movement() -> void :
    if _fear_active:
        velocity = Vector2.ZERO
        if walkTimer:
            walkTimer.stop()
        move_and_slide()
        return
    var x_mov = Input.get_action_strength("right") - Input.get_action_strength("left")
    var y_mov = Input.get_action_strength("down") - Input.get_action_strength("up")
    var mov = Vector2(x_mov, y_mov)


    if _confusion_active:
        mov = - mov

    if mov != Vector2.ZERO:
        last_movement = mov
    else:
        if last_movement == Vector2.ZERO:
            last_movement = Vector2.UP

    velocity = mov.normalized() * movement_speed
    move_and_slide()


func attack():
    if icespear_level > 0 and not _is_weapon_disabled("icespear"):
        iceSpearTimer.wait_time = icespear_attackspeed * (1 - spell_cooldown)
        if iceSpearTimer.is_stopped():
            iceSpearTimer.start()
    if tornado_level > 0 and not _is_weapon_disabled("tornado"):
        tornadoTimer.wait_time = tornado_attackspeed * (1 - spell_cooldown)
        if tornadoTimer.is_stopped():
            tornadoTimer.start()
    if javelin_level > 0 and not _is_weapon_disabled("javelin"):
        spawn_javelin()
    if metalSpike_level > 0 and not _is_weapon_disabled("metalSpike"):
        spawn_metalSpike()

    if bomb_banger_level > 0 and BombBangerTimer and not _is_weapon_disabled("bomb_banger"):
        BombBangerTimer.wait_time = bomb_banger_attackspeed * (1 - spell_cooldown)
        if BombBangerTimer.is_stopped():
            BombBangerTimer.start()
    elif BombBangerTimer and BombBangerAttackTimer:
        BombBangerTimer.stop()
        BombBangerAttackTimer.stop()

    if bone_smash_level > 0 and BoneSmashTimer and not _is_weapon_disabled("bone_smash"):
        BoneSmashTimer.wait_time = bone_smash_attackspeed * (1 - spell_cooldown)
        if BoneSmashTimer.is_stopped():
            BoneSmashTimer.start()
    elif BoneSmashTimer and BoneSmashAttackTimer:
        BoneSmashTimer.stop()
        BoneSmashAttackTimer.stop()

    if mosh_level > 0 and moshTimer and not _is_weapon_disabled("mosh"):
        moshTimer.wait_time = mosh_attackspeed * (1 - spell_cooldown)
        if moshTimer.is_stopped():
            moshTimer.start()
    elif moshTimer and moshAttackTimer:
        moshTimer.stop()
        moshAttackTimer.stop()
    if pentagram_level > 0 and pentagramTimer and not _is_weapon_disabled("pentagram"):
        pentagramTimer.wait_time = pentagram_attackspeed * (1 - spell_cooldown)
        if pentagramTimer.is_stopped():
            pentagramTimer.start()
    elif pentagramTimer and pentagramAttackTimer:
        pentagramTimer.stop()
        pentagramAttackTimer.stop()
    if iceSpikes_level > 0 and iceSpikesTimer and not _is_weapon_disabled("iceSpikes"):
        iceSpikesTimer.wait_time = iceSpikes_attackspeed * (1 - spell_cooldown)
        if iceSpikesTimer.is_stopped():
            iceSpikesTimer.start()
    elif iceSpikesTimer and iceSpikesAttackTimer:
        iceSpikesTimer.stop()
        iceSpikesAttackTimer.stop()
    if beer_level > 0 and beerTimer and not _is_weapon_disabled("beer"):
        beerTimer.wait_time = beer_attackspeed * (1 - spell_cooldown)
        if beerTimer.is_stopped():
            beerTimer.start()
    elif beerTimer and beerAttackTimer:
        beerTimer.stop()
        beerAttackTimer.stop()
    if razor_level > 0 and RazorTimer and not _is_weapon_disabled("razor"):

        if RazorTimer.is_stopped():
            RazorTimer.start()
    elif RazorTimer and RazorAttackTimer:

        RazorTimer.stop()
        RazorAttackTimer.stop()
    if runeAxe_level > 0 and not _is_weapon_disabled("runeAxe"):
        if RuneAxeTimer.is_stopped():
            RuneAxeTimer.start()
    else:
        RuneAxeTimer.stop()
        RuneAxeAttackTimer.stop()
    if treble_level > 0 and TrebleTimer and not _is_weapon_disabled("treble"):
        TrebleTimer.wait_time = treble_attackspeed * (1 - spell_cooldown)
        if TrebleTimer.is_stopped():
            TrebleTimer.start()

    elif TrebleTimer and TrebleAttackTimer:
        TrebleTimer.stop()
        TrebleAttackTimer.stop()

    if bass_level > 0 and BassTimer and not _is_weapon_disabled("bass"):
        BassTimer.wait_time = bass_attackspeed * (1 - spell_cooldown)
        if BassTimer.is_stopped():
            BassTimer.start()

    elif BassTimer and BassAttackTimer:
        BassTimer.stop()
        BassAttackTimer.stop()

    if amp_wave_level > 0 and AmpWaveTimer and not _is_weapon_disabled("amp_wave"):
        AmpWaveTimer.wait_time = amp_wave_attackspeed * (1 - spell_cooldown)
        if AmpWaveTimer.is_stopped():
            AmpWaveTimer.start()
    if rebellion_level > 0 and RebellionTimer and not _is_weapon_disabled("rebellion"):
        RebellionTimer.wait_time = rebellion_attackspeed * (1 - spell_cooldown)
        if RebellionTimer.is_stopped():
            RebellionTimer.start()
    if corpse_rain_level > 0 and CorpseRainTimer and not _is_weapon_disabled("corpse_rain"):
        CorpseRainTimer.wait_time = corpse_rain_attackspeed * (1 - spell_cooldown)
        if CorpseRainTimer.is_stopped():
            CorpseRainTimer.start()

    elif CorpseRainTimer and CorpseRainAttackTimer:
        CorpseRainTimer.stop()
        CorpseRainAttackTimer.stop()


func _on_hurt_box_hurt(damage, _angle, _knockback):
    if debug_god_mode:
        return
    if guitars and guitars.block():
        return
    hp -= clamp(damage - armor, 1.0, 999.0)
    healthBar.max_value = maxhp
    healthBar.value = hp
    _flash_player_tint(Color(1, 0.25, 0.25, 1.0), 0.18)
    if hp <= 0:
        death()

func _toggle_pause_menu() -> void :
    # Ensure pause menu exists; create it if missing so ESC always works
    if pause_menu == null:
        print("_toggle_pause_menu: pause_menu is null — creating a new instance")
        pause_menu = PauseMenuScene.instantiate()
        # Add to GUI if available, else to root
        var target := get_node_or_null("GUILayer/GUI")
        if target:
            target.call_deferred("add_child", pause_menu)
        else:
            get_tree().get_root().call_deferred("add_child", pause_menu)
        pause_menu.call_deferred("open")
        call_deferred("_finish_pause_menu_setup", pause_menu)
        return

    if get_tree().paused and pause_menu.visible:
        print("_toggle_pause_menu: resuming")
        _on_pause_resume()
    else:
        print("_toggle_pause_menu: pausing and opening pause_menu")
        get_tree().paused = true
        pause_menu.call_deferred("open")

func _on_pause_resume() -> void :
    if pause_menu:
        pause_menu.call("close")
    get_tree().paused = false

func _on_pause_quit() -> void :
    Global.career.finish("quit")
    if pause_menu:
        pause_menu.call("close")
    get_tree().paused = false
    process_mode = Node.PROCESS_MODE_DISABLED
    Global.return_home(true)

func _map_debug_key(event: InputEventKey) -> String:
    if event.keycode == KEY_CTRL:
        return "CTRL"
    if event.keycode == KEY_M:
        return "M"
    if event.keycode == KEY_S:
        return "S"
    return ""

func _advance_debug_sequence(step: String) -> void :
    if _debug_seq_index < _debug_seq.size() and step == _debug_seq[_debug_seq_index]:
        _debug_seq_index += 1
        _debug_seq_timer = DEBUG_SEQ_TIMEOUT
        if _debug_seq_index >= _debug_seq.size():
            _debug_seq_index = 0
            _show_debug_menu()
        return
    if step == "CTRL":
        _debug_seq_index = 1
        _debug_seq_timer = DEBUG_SEQ_TIMEOUT
    else:
        _debug_seq_index = 0
        _debug_seq_timer = 0.0

func _update_debug_seq_timer(delta: float) -> void :
    if _debug_seq_timer > 0.0:
        _debug_seq_timer -= delta
        if _debug_seq_timer <= 0.0:
            _debug_seq_index = 0
            _debug_seq_timer = 0.0

func _mount_run_editor() -> void:
    if not OS.is_debug_build() or is_instance_valid(editor_layer):
        return
    editor_layer = preload("res://Player/GUI/editor_launcher.gd").new()
    editor_layer.name = "RunEditorLayer"
    add_child(editor_layer)
    editor_button = editor_layer.get_node("OpenEditor")

func _show_debug_menu() -> void:
    if not OS.is_debug_build() or get_tree().paused or cases.opened or hp <= 0:
        return
    _mount_run_editor()
    if not is_instance_valid(debug_menu):
        debug_menu = DebugMenuScene.instantiate()
        editor_layer.add_child(debug_menu)
        debug_menu.set_player(self)
    get_tree().paused = true
    debug_menu.open()

func _process(_delta: float) -> void:
    pass  # debug stats label disabled for production


# Debug helpers - create a small on-screen label showing luck/crit for quick verification
func _create_debug_stats_label() -> void:
    if not gui_node:
        return
    if _debug_stats_label and is_instance_valid(_debug_stats_label):
        return
    _debug_stats_label = Label.new()
    _debug_stats_label.name = "DebugStats"
    _debug_stats_label.modulate = Color(1,1,0.6)
    _debug_stats_label.anchor_left = 0
    _debug_stats_label.anchor_top = 0
    _debug_stats_label.anchor_right = 0
    _debug_stats_label.anchor_bottom = 0
    _debug_stats_label.position = Vector2(8, 8)
    _debug_stats_label.z_index = 1000
    gui_node.add_child(_debug_stats_label)

func _update_debug_stats_label() -> void:
    if not _debug_stats_label:
        return
    var luck = "n/a"
    if has_method("get_effective_luck"):
        luck = str(int(round(get_effective_luck() * 100))) + "%"
    elif "luck_base" in self:
        luck = str(int(round((luck_base + luck_run_bonus) * 100))) + "%"
    var cc = str(int(round(get_effective_crit_chance() * 100))) + "%"
    var cd = str(int(round(get_effective_crit_damage_multiplier() * 100))) + "%"
    _debug_stats_label.text = "Luck: %s  Crit: %s  CritDmg: %s" % [luck, cc, cd]


func heal(amount: int) -> void :

    hp = min(hp + amount, maxhp)
    if healthBar:
        healthBar.value = hp
    _flash_player_tint(Color(0.5, 1.0, 0.5, 1.0), 0.2)

func _flash_player_tint(color: Color, duration: float) -> void :
    if not sprite:
        return
    var t: = create_tween()
    t.tween_property(sprite, "modulate", color, duration * 0.5)
    t.tween_property(sprite, "modulate", _get_status_tint(), duration * 0.5)

func _get_status_tint() -> Color:
    if _fear_active:
        return FEAR_TINT
    if _poison_active:
        return POISON_TINT
    if _confusion_active:
        return CONFUSION_TINT
    return Color.WHITE

func apply_fear(duration: float = 2.0) -> void :

    _fear_token += 1
    var token: = _fear_token
    _fear_active = true
    if sprite:
        _fear_base_sprite_pos = sprite.position
        _fear_shiver_t = 0.0
        sprite.modulate = FEAR_TINT
    if walkTimer:
        walkTimer.stop()
    velocity = Vector2.ZERO
    if get_tree() == null:
        return
    await get_tree().create_timer(max(duration, 0.05),false).timeout
    if token != _fear_token:
        return
    _fear_active = false
    if sprite:
        sprite.modulate = _get_status_tint()
        sprite.position = _fear_base_sprite_pos

func apply_poison(duration: float = 4.0, tick_damage: int = 1, tick_interval: float = 0.5) -> void :

    _poison_token += 1
    var token: int = _poison_token
    _poison_active = true
    if sprite and not _fear_active:
        sprite.modulate = _get_status_tint()
    if get_tree() == null:
        return
    var remaining: float = max(duration, 0.05)
    var tick: float = max(tick_interval, 0.1)
    var elapsed: float = 0.0
    while elapsed + 0.0001 < remaining:
        await get_tree().create_timer(tick).timeout
        if token != _poison_token:
            return
        if debug_god_mode or (guitars and guitars.grace>0):
            elapsed += tick
            continue
        hp -= int(max(tick_damage, 0))
        if healthBar:
            healthBar.max_value = maxhp
            healthBar.value = hp
        if hp <= 0:
            death()
            return
        elapsed += tick
    if token != _poison_token:
        return
    _poison_active = false
    if sprite:
        sprite.modulate = _get_status_tint()

func _update_fear_shiver(delta: float) -> void :
    if not sprite:
        return
    if not _fear_active:
        return
    _fear_shiver_t += delta

    var amp: = 3.0
    var shake: = sin(_fear_shiver_t * 55.0) * amp + sin(_fear_shiver_t * 89.0) * (amp * 0.6)
    sprite.position = _fear_base_sprite_pos + Vector2(shake, 0.0)

func apply_confusion(duration: float = 5.0) -> void :

    _confusion_token += 1
    var token: = _confusion_token
    _confusion_active = true
    if sprite and not _fear_active and not _poison_active:
        sprite.modulate = CONFUSION_TINT
    if get_tree() == null:
        return
    await get_tree().create_timer(max(duration, 0.05)).timeout
    if token != _confusion_token:
        return
    _confusion_active = false
    if sprite:
        sprite.modulate = _get_status_tint()

func disable_random_weapon(duration: float = 5.0) -> void :


    var acquired_weapon_bases: Dictionary = {}
    for upgrade in collected_upgrades:
        if not UpgradeDb.UPGRADES.has(upgrade):
            continue
        var data: Dictionary = UpgradeDb.UPGRADES[upgrade]
        if data.get("type", "") == "weapon":
            var base: = _base_name(upgrade)
            if not ascensions.spent.has(base): acquired_weapon_bases[base] = true

    var active_weapons: Array[String] = []
    for base in acquired_weapon_bases.keys():
        active_weapons.append(base)

    if active_weapons.size() == 0:
        return

    _weapon_disable_token += 1
    var token: = _weapon_disable_token
    _disabled_weapon_key = active_weapons[randi() % active_weapons.size()]
    _weapon_disabled = true


    _stop_weapon_timer(_disabled_weapon_key)


    _update_weapon_disabled_visual(true)

    if get_tree() == null:
        return
    await get_tree().create_timer(max(duration, 0.05)).timeout
    if token != _weapon_disable_token:
        return
    _weapon_disabled = false


    if not ascensions.spent.has(_disabled_weapon_key): _restart_weapon_timer(_disabled_weapon_key)

    _update_weapon_disabled_visual(false)
    _disabled_weapon_key = ""

func _update_weapon_disabled_visual(disabled: bool) -> void :
    if collectedWeapons == null:
        return
    for child in collectedWeapons.get_children():
        if child.has_method("set_disabled"):
            var upgrade_val = child.get("upgrade")
            if upgrade_val and _base_name(str(upgrade_val)) == _disabled_weapon_key:
                child.set_disabled(disabled)
                return

func _stop_weapon_timer(weapon_key: String) -> void :

    match weapon_key:
        "icespear":
            if iceSpearTimer: iceSpearTimer.stop()
            if iceSpearAttackTimer: iceSpearAttackTimer.stop()
        "tornado":
            if tornadoTimer: tornadoTimer.stop()
            if tornadoAttackTimer: tornadoAttackTimer.stop()
        "mosh":
            if moshTimer: moshTimer.stop()
            if moshAttackTimer: moshAttackTimer.stop()
        "pentagram":
            if pentagramTimer: pentagramTimer.stop()
            if pentagramAttackTimer: pentagramAttackTimer.stop()

            if pentagram_instance and is_instance_valid(pentagram_instance):
                pentagram_instance.visible = false
                pentagram_instance.set_process(false)
                pentagram_instance.set_physics_process(false)
        "iceSpikes":
            if iceSpikesTimer: iceSpikesTimer.stop()
            if iceSpikesAttackTimer: iceSpikesAttackTimer.stop()
        "beer":
            if beerTimer: beerTimer.stop()
            if beerAttackTimer: beerAttackTimer.stop()
        "razor":
            if RazorTimer: RazorTimer.stop()
            if RazorAttackTimer: RazorAttackTimer.stop()
        "runeAxe":
            if RuneAxeTimer: RuneAxeTimer.stop()
            if RuneAxeAttackTimer: RuneAxeAttackTimer.stop()
        "treble":
            if TrebleTimer: TrebleTimer.stop()
            if TrebleAttackTimer: TrebleAttackTimer.stop()
        "bass":
            if BassTimer: BassTimer.stop()
            if BassAttackTimer: BassAttackTimer.stop()
        "amp_wave":
            if AmpWaveTimer: AmpWaveTimer.stop()
        "rebellion":
            if RebellionTimer: RebellionTimer.stop()
            if RebellionAttackTimer: RebellionAttackTimer.stop()
        "corpse_rain":
            if CorpseRainTimer: CorpseRainTimer.stop()
            if CorpseRainAttackTimer: CorpseRainAttackTimer.stop()
        "bomb_banger":
            if BombBangerTimer: BombBangerTimer.stop()
            if BombBangerAttackTimer: BombBangerAttackTimer.stop()
        "bone_smash":
            if BoneSmashTimer: BoneSmashTimer.stop()
            if BoneSmashAttackTimer: BoneSmashAttackTimer.stop()
        "javelin":

            var javelin_base = get_node_or_null("Attack/JavelinBase")
            if javelin_base:
                javelin_base.visible = false
        "metalSpike":

            for spike in metalSpike_instances:
                if spike and is_instance_valid(spike):
                    spike.visible = false
                    spike.set_process(false)
                    spike.set_physics_process(false)
        "galdr":

            if galdr_node and is_instance_valid(galdr_node):
                galdr_node.queue_free()
                galdr_node = null

func _restart_weapon_timer(weapon_key: String) -> void :
    if ascensions.spent.has(weapon_key):
        return

    match weapon_key:
        "icespear":
            if icespear_level > 0 and iceSpearTimer: iceSpearTimer.start()
        "tornado":
            if tornado_level > 0 and tornadoTimer: tornadoTimer.start()
        "mosh":
            if mosh_level > 0 and moshTimer: moshTimer.start()
        "pentagram":
            if pentagram_level > 0 and pentagramTimer: pentagramTimer.start()

            if pentagram_instance and is_instance_valid(pentagram_instance):
                pentagram_instance.visible = true
                pentagram_instance.set_process(true)
                pentagram_instance.set_physics_process(true)
        "iceSpikes":
            if iceSpikes_level > 0 and iceSpikesTimer: iceSpikesTimer.start()
        "beer":
            if beer_level > 0 and beerTimer: beerTimer.start()
        "razor":
            if razor_level > 0 and RazorTimer: RazorTimer.start()
        "runeAxe":
            if runeAxe_level > 0 and RuneAxeTimer: RuneAxeTimer.start()
        "treble":
            if treble_level > 0 and TrebleTimer: TrebleTimer.start()
        "bass":
            if bass_level > 0 and BassTimer: BassTimer.start()
        "amp_wave":
            if amp_wave_level > 0 and AmpWaveTimer: AmpWaveTimer.start()
        "rebellion":
            if rebellion_level > 0 and RebellionTimer: RebellionTimer.start()
        "corpse_rain":
            if corpse_rain_level > 0 and CorpseRainTimer: CorpseRainTimer.start()
        "bomb_banger":
            if bomb_banger_level > 0 and BombBangerTimer: BombBangerTimer.start()
        "bone_smash":
            if bone_smash_level > 0 and BoneSmashTimer: BoneSmashTimer.start()
        "javelin":

            var javelin_base = get_node_or_null("Attack/JavelinBase")
            if javelin_base:
                javelin_base.visible = true
        "metalSpike":

            for spike in metalSpike_instances:
                if spike and is_instance_valid(spike):
                    spike.visible = true
                    spike.set_process(true)
                    spike.set_physics_process(true)
        "galdr":

            if galdr_level > 0 and galdr_node == null and galdr_chant_scene:
                galdr_node = galdr_chant_scene.instantiate()
                if galdr_node:
                    if galdr_node.has_method("set_level"):
                        galdr_node.call("set_level", galdr_level)
                    else:
                        galdr_node.level = galdr_level
                    add_child(galdr_node)

func _is_weapon_disabled(weapon_key: String) -> bool:
    return _weapon_disabled and _disabled_weapon_key == weapon_key

func _update_pickup_radius() -> void :
    var shape: = grab_collision.shape as CircleShape2D
    if not shape:
        return
    shape.radius = base_grab_radius + pickup_radius_bonus


func _on_ice_spear_timer_timeout():
    icespear_ammo = mini(1 + additional_attacks, MAX_ICESPEAR_AMMO)
    iceSpearAttackTimer.start()


func _on_ice_spear_attack_timer_timeout():
    if shot_budget.available("ice_spear") <= 0:
        icespear_ammo = 0
        iceSpearAttackTimer.stop()
        return
    if icespear_ammo > 0:
        var icespear_attack = iceSpear.instantiate()
        icespear_attack.position = position
        icespear_attack.level = icespear_level
        add_child(icespear_attack)
        icespear_ammo -= 1
        if icespear_ammo > 0:
            iceSpearAttackTimer.start()
        else:
            iceSpearAttackTimer.stop()


func _on_tornado_timer_timeout():

    spawn_tornado()

    tornadoAttackTimer.start()

func _on_tornado_attack_timer_timeout():


    tornadoAttackTimer.stop()


func _on_pentagram_timer_timeout():
    if pentagram_level > 0:
        if pentagram_instance == null:
            pentagram_instance = pentagram.instantiate()
            pentagram_instance.level = pentagram_level
            get_parent().add_child(pentagram_instance)
        else:
            pentagram_instance.level = pentagram_level
            pentagram_instance.update_stats()
        pentagramAttackTimer.start()


func _on_pentagram_attack_timer_timeout():
    pass


func _on_ice_spikes_timer_timeout():
    iceSpikes_ammo = mini(iceSpikes_ammo + iceSpikes_baseammo + additional_attacks, MAX_ICESPIKES_AMMO)
    iceSpikesAttackTimer.start()


func _on_ice_spikes_attack_timer_timeout():
    if shot_budget.available("ice_spikes") <= 0:
        iceSpikes_ammo = 0
        iceSpikesAttackTimer.stop()
        return
    if iceSpikes_ammo > 0:
        var ice_spikes_attack = ice_spikes.instantiate()
        var viewport_rect = get_viewport_rect()
        var camera_pos = camera2d.global_position if camera2d else global_position
        var spawn_pos = Vector2(
            camera_pos.x - viewport_rect.size.x / 2 + randf() * viewport_rect.size.x, 
            camera_pos.y - viewport_rect.size.y / 2 + randf() * viewport_rect.size.y
        )
        ice_spikes_attack.global_position = spawn_pos
        ice_spikes_attack.level = iceSpikes_level
        get_parent().add_child(ice_spikes_attack)
        iceSpikes_ammo -= 1
        if iceSpikes_ammo > 0:
            iceSpikesAttackTimer.start()
        else:
            iceSpikesAttackTimer.stop()

func _pick_enemy_pos_fallback() -> Vector2:
    var enemies = get_tree().get_nodes_in_group("enemy")
    if enemies.size() > 0:
        return enemies.pick_random().global_position
    return global_position + Vector2(0, 200)

func _pick_enemy_pos_in_view_or_fallback() -> Vector2:
    var enemies = get_tree().get_nodes_in_group("enemy")
    if enemies.is_empty():
        return _pick_enemy_pos_fallback()

    var viewport: = get_viewport()
    var view_size: Vector2 = viewport.get_visible_rect().size if viewport else get_viewport_rect().size
    var cam: Camera2D = camera2d if camera2d else (viewport.get_camera_2d() if viewport else null)
    if cam:
        var zoomed: = view_size * cam.zoom
        var half: = zoomed * 0.5
        var center: = cam.global_position
        var in_view: Array = []
        for e in enemies:
            if e == null:
                continue
            var p: Vector2 = e.global_position
            if abs(p.x - center.x) <= half.x and abs(p.y - center.y) <= half.y:
                in_view.append(e)
        if in_view.size() > 0:
            return in_view.pick_random().global_position

    return enemies.pick_random().global_position

func _on_beer_timer_timeout():
    beer_ammo = mini(beer_ammo + beer_baseammo + additional_attacks, MAX_BEER_AMMO)
    beerAttackTimer.start()


func _on_beer_attack_timer_timeout():
    if shot_budget.available("beer") <= 0:
        beer_ammo = 0
        beerAttackTimer.stop()
        return
    if beer_ammo > 0:
        var beer_attack = beer.instantiate() as Area2D
        get_parent().add_child(beer_attack)
        beer_attack.set("level", beer_level)
        beer_attack.global_position = global_position + Vector2(0, -10)
        beer_ammo -= 1
        if beer_ammo > 0:
            beerAttackTimer.start()
        else:
            beerAttackTimer.stop()

func _spawn_rune_axe_slice(dir: int) -> void :

    var slice = runeAxe_scene.instantiate() as Area2D


    add_child(slice)


    slice.position = AXE_SPAWN_OFFSET


    slice.damage = 2 + runeAxe_level


    slice.start_swing(dir)

func spawn_javelin():
    var desired_count = mini(javelin_ammo + additional_attacks, MAX_JAVELIN_AMMO)
    var current_count = javelinBase.get_child_count()


    while current_count < desired_count:
        var javelin_spawn = javelin.instantiate()
        javelin_spawn.global_position = global_position
        javelinBase.add_child(javelin_spawn)
        current_count += 1


    while current_count > desired_count:
        var child = javelinBase.get_child(current_count - 1)
        if is_instance_valid(child):
            child.queue_free()
        current_count -= 1


    var get_javelins = javelinBase.get_children()
    for i in get_javelins:
        if i.has_method("update_javelin"):
            i.update_javelin()

func spawn_metalSpike():

    for spike in metalSpike_instances:
        if is_instance_valid(spike):
            spike.queue_free()
    metalSpike_instances.clear()



    var base_count: int = 1
    if metalSpike_level >= 2:
        base_count = 2
    if metalSpike_level >= 4:
        base_count = 3


    var total_spikes: int = mini(base_count + additional_attacks, MAX_METALSPIKE_AMMO)


    if total_spikes <= 1:
        total_spikes = 1


    var angle_step: float = TAU / float(total_spikes)


    for i in range(total_spikes):
        var spike = metalSpike.instantiate() as Node2D
        spike.level = metalSpike_level
        spike.angle = angle_step * i
        spike.orbit_radius = orbit_radius
        add_child(spike)
        metalSpike_instances.append(spike)

func spawn_tornado():

    var slots := shot_budget.available("tornado")
    if slots <= 0:
        return


    var base_count: int = 1
    if tornado_level >= 2:
        base_count = 3
    var total: int = mini(base_count + additional_attacks, MAX_TORNADO_AMMO)
    if total <= 0:
        return


    var base_angle = last_movement.angle()
    for i in range(mini(total, slots)):
        var tw = tornado.instantiate() as Area2D


        tw.global_position = global_position
        tw.level = tornado_level
        tw.last_movement = last_movement


        tw.max_time_alive = 5.0
        tw.homing_radius = 300.0


        tw.add_to_group("enemy_tornado")


        var dir_vec: Vector2
        if tornado_level == 4:

            var theta = TAU * float(i) / float(total)
            dir_vec = Vector2(cos(theta), sin(theta))
        else:

            var t: float = float(i) / float(total - 1) if total > 1 else 0.5
            var jitter = -10.0 + 20.0 * t
            var theta = base_angle + deg_to_rad(jitter)
            dir_vec = Vector2(cos(theta), sin(theta))
        tw.angle = dir_vec

        add_child(tw)


func _on_MoshTimer_timeout():
    if moshTimer and moshAttackTimer:

        mosh_ammo = mini(mosh_baseammo + additional_attacks, MAX_MOSH_AMMO)
        if mosh_ammo > 0 and moshAttackTimer.is_stopped():
            moshAttackTimer.start()
    else:
        push_error("MoshTimer or MoshAttackTimer is null in _on_MoshTimer_timeout")


func _on_MoshAttackTimer_timeout():
    if moshAttackTimer:

        if mosh_ammo > 0:
            spawn_mosh()
            mosh_ammo -= 1
            if mosh_ammo > 0:
                moshAttackTimer.start()
            else:
                moshAttackTimer.stop()
    else:
        push_error("MoshAttackTimer is null in _on_MoshAttackTimer_timeout")

func spawn_mosh() -> void :
    if shot_budget.available("mosh_projectile") < (4 if mosh_level == 4 else 1):
        return

    var base_dir = last_movement.normalized()

    if mosh_level == 4:

        for i in range(4):
            var proj = mosh_projectile_scene.instantiate()
            proj.global_position = global_position

            proj.direction = base_dir.rotated(i * PI * 0.5)
            proj.camera2d = camera2d
            proj.level = mosh_level
            get_parent().add_child(proj)
    else:

        var proj = mosh_projectile_scene.instantiate()
        proj.global_position = global_position
        proj.direction = base_dir
        proj.camera2d = camera2d
        proj.level = mosh_level
        get_parent().add_child(proj)



func get_random_target():
    if enemy_close.size() > 0:
        return enemy_close.pick_random().global_position
    else:
        return Vector2.UP


func _on_enemy_detection_area_body_entered(body):
    if not enemy_close.has(body):
        enemy_close.append(body)


func _on_enemy_detection_area_body_exited(body):
    if enemy_close.has(body):
        enemy_close.erase(body)


func _on_grab_area_area_entered(area):
    if area.is_in_group("loot"):
        if "target" in area:
            area.target = self


func _on_collect_area_area_entered(area):
    if area.is_in_group("loot"):
        var gem_exp = area.collect()
        calculate_experience(gem_exp)


func calculate_experience(gem_exp: int) -> void :

    var boosted_exp: int = int(ceil(gem_exp * xp_multiplier))

    var exp_required: = calculate_experiencecap()
    collected_experience += boosted_exp

    if experience + collected_experience >= exp_required:
        collected_experience -= exp_required - experience
        experience_level += 1
        Global.career.reached(experience_level)
        experience = 0
        exp_required = calculate_experiencecap()
        levelup()
    else:
        experience += collected_experience
        collected_experience = 0

    set_expbar(experience, exp_required)

func calculate_experiencecap() -> int:
    # Tightened XP curve: early levels require significantly more XP to slow leveling pace.
    # Level 1-19:  level * 8  (was: level * 5)
    # Level 20-39: 152 + (level - 19) * 12  (was: 95 + ... * 8)
    # Level 40+:   392 + (level - 39) * 18  (was: 255 + ... * 12)
    var exp_cap: int
    if experience_level < 20:
        exp_cap = experience_level * 8
    elif experience_level < 40:
        exp_cap = 152 + (experience_level - 19) * 12
    else:
        exp_cap = 392 + (experience_level - 39) * 18
    return exp_cap

func set_expbar(set_value = 1, set_max_value = 100):
    expBar.value = set_value
    expBar.max_value = set_max_value


func levelup():
    if sndLevelUpOverride:
        sndLevelUp.stream = sndLevelUpOverride
    sndLevelUp.play()
    lblLevel.text = str("Level: ", experience_level)

    if levelPanel:

        levelPanel.anchor_left = 0.5
        levelPanel.anchor_right = 0.5

        var panel_w = levelPanel.custom_minimum_size.x if levelPanel.custom_minimum_size.x > 0 else 360

        levelPanel.offset_left = - int(panel_w / 2)
        levelPanel.offset_right = int(panel_w / 2)
        levelPanel.offset_top = -180

        var _tween = levelPanel.create_tween()
        _tween.tween_property(levelPanel, "offset_top", 40.0, 0.25).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
        _tween.play()
    else:
        var _tween = null
    levelPanel.visible = true
    _draw_choices()

var rolls_left := 1
var skips_left := 1
var bans_left := 1
var banning := false
var banned := {}
var choice_tools
var avoid := []

func _clear_choices():
    for card in upgradeOptions.get_children():
        upgradeOptions.remove_child(card)
        card.queue_free()
    upgrade_options.clear()
    banning = false

func _choice_action(n:int):
    if not levelPanel.visible or not get_tree().paused or cases.opened or Global.career.data.run.get("bare",false): return
    if n==0 and rolls_left>0 and not upgrade_options.is_empty():
        rolls_left -= 1
        avoid = upgrade_options.duplicate()
        _clear_choices()
        _draw_choices()
    elif n==1 and bans_left>0:
        banning = not banning
        _choice_bar()
        _focus_first_upgrade_card()
    elif n==2 and skips_left>0:
        skips_left -= 1
        _clear_choices()
        levelPanel.hide()
        get_tree().paused = false
        calculate_experience(0)

func _choice_bar():
    if not is_instance_valid(choice_tools):
        choice_tools=HBoxContainer.new()
        levelPanel.add_child(choice_tools)
        choice_tools.position=Vector2(171,10)
        for i in 3:
            var b=Button.new()
            b.custom_minimum_size=Vector2(139,34)
            b.add_theme_font_size_override("font_size",13)
            b.pressed.connect(_choice_action.bind(i))
            choice_tools.add_child(b)
    choice_tools.visible = not Global.career.data.run.get("bare",false)
    var allowed = false
    for key in upgrade_options:
        if _base_name(key)+"1" not in collected_upgrades: allowed=true
    var amounts=[rolls_left,bans_left,skips_left]
    for i in 3:
        var btn = choice_tools.get_child(i)
        btn.text = ["Reroll","Banish","Skip"][i]+"  ×"+str(amounts[i])
        btn.disabled=amounts[i]<=0 or (i==1 and not allowed) or (i==0 and upgrade_options.is_empty())
        if i==1 and banning: btn.text="Cancel banish"
    var heading=levelPanel.get_node_or_null("lbl_LevelUP")
    if heading:
        heading.text=("Pick new" if banning else "Level up") if choice_tools.visible else "Bare Bones"
        heading.offset_right=-455.0 if choice_tools.visible else 0.0
        heading.add_theme_font_size_override("font_size",18)
    for card in upgradeOptions.get_children():
        card.modulate = Color("ff827c") if banning and _base_name(card.item)+"1" not in collected_upgrades else Color.WHITE

func _draw_choices():
    upgradeOptions.offset_left=65
    upgradeOptions.offset_right=-65
    upgradeOptions.offset_top=54
    upgradeOptions.add_theme_constant_override("separation",9)
    var options = 0
    var optionsmax = 3
    while options < optionsmax:
        var choice_item = get_random_item()
        if choice_item==null and not avoid.is_empty():
            avoid.clear()
            choice_item=get_random_item()
        if choice_item == null:
            if options > 0:
                break
            choice_item = "food"
        var option_choice = itemOptions.instantiate()
        upgradeOptions.add_child(option_choice)

        if option_choice and choice_item != null:
            if option_choice.has_method("set_item_value"):
                option_choice.set_item_value(choice_item)
            else:

                option_choice.item = choice_item
                if option_choice.has_method("_populate"):
                    option_choice._populate()
        options += 1
    avoid.clear()
    _choice_bar()
    get_tree().paused = true
    # Wire up focus chain and auto-focus first card for controller navigation
    call_deferred("_focus_first_upgrade_card")


# Connects left/right focus neighbors between upgrade cards and grabs focus on
# the first card so the gamepad d-pad immediately navigates between choices.
func _focus_first_upgrade_card() -> void:
    if not upgradeOptions:
        return
    var cards: Array = upgradeOptions.get_children()
    if cards.is_empty():
        return
    # Wire left/right neighbors in a wraparound chain
    for i in range(cards.size()):
        var card: Control = cards[i] as Control
        if not card:
            continue
        var prev: Control = cards[(i - 1 + cards.size()) % cards.size()] as Control
        var next: Control = cards[(i + 1) % cards.size()] as Control
        if prev:
            card.focus_neighbor_left = prev.get_path()
        if next:
            card.focus_neighbor_right = next.get_path()
    # Auto-focus the first card
    var first: Control = cards[0] as Control
    if first and first.focus_mode != Control.FOCUS_NONE:
        first.grab_focus()


func upgrade_character(upgrade, editing := false):
    if silent_run and UpgradeDb.UPGRADES.get(upgrade,{}).get("type")=="weapon": return
    if banning and not editing and levelPanel.visible:
        var base_id = _base_name(upgrade)
        if bans_left<=0 or upgrade not in upgrade_options or base_id+"1" in collected_upgrades:
            return
        bans_left-=1
        banned[base_id]=true
        _clear_choices()
        _draw_choices()
        return
    if ascensions.spent.has(_base_name(upgrade)):
        return
    if OS.is_debug_build():
        run_editor.remember(self, _base_name(upgrade))
    var old_mosh_level = mosh_level
    var old_pentagram_level = pentagram_level
    var old_iceSpikes_level = iceSpikes_level
    var old_beer_level = beer_level
    var old_treble_level = treble_level
    var old_bass_level = bass_level
    var old_amp_wave_level = amp_wave_level
    var old_corpse_rain_level = corpse_rain_level
    match upgrade:
        "icespear1":
            icespear_level = 1
            icespear_baseammo += 1
        "icespear2":
            icespear_level = 2
            icespear_baseammo += 1
        "icespear3":
            icespear_level = 3
        "icespear4":
            icespear_level = 4
            icespear_baseammo += 2
        "tornado1":
            tornado_level = 1
            tornado_baseammo += 1
        "tornado2":
            tornado_level = 2
            tornado_baseammo += 1
        "tornado3":
            tornado_level = 3
            tornado_attackspeed -= 0.5
        "tornado4":
            tornado_level = 4
            tornado_baseammo += 1
        "javelin1":
            javelin_level = 1
            javelin_ammo = 1
        "javelin2":
            javelin_level = 2
        "javelin3":
            javelin_level = 3
        "javelin4":
            javelin_level = 4
        "metalSpike1":
            metalSpike_level = 1
            metalSpike_ammo = 1
        "metalSpike2":
            metalSpike_level = 2
        "metalSpike3":
            metalSpike_level = 3
        "metalSpike4":
            metalSpike_level = 4
            metalSpike_baseammo += 2
        "bomb_banger1":
            bomb_banger_level = 1
            bomb_banger_baseammo = max(bomb_banger_baseammo, 1)
            bomb_banger_attackspeed = 3.0
            if BombBangerTimer: BombBangerTimer.start()
        "bomb_banger2":
            bomb_banger_level = 2
            bomb_banger_attackspeed = 2.5
            if BombBangerTimer: BombBangerTimer.start()
        "bomb_banger3":
            bomb_banger_level = 3
            bomb_banger_attackspeed = 2.0
            if BombBangerTimer: BombBangerTimer.start()
        "bomb_banger4":
            bomb_banger_level = 4
            bomb_banger_attackspeed = 1.6
            if BombBangerTimer: BombBangerTimer.start()
        "bone_smash1":
            bone_smash_level = 1
            bone_smash_baseammo = max(bone_smash_baseammo, 1)
            bone_smash_damage = 8
            bone_smash_speed = 600.0
            bone_smash_attackspeed = 4.0
            if BoneSmashTimer: BoneSmashTimer.start()
        "bone_smash2":
            bone_smash_level = 2
            bone_smash_baseammo = max(bone_smash_baseammo, 1)
            bone_smash_damage = 10
            bone_smash_speed = 650.0
            bone_smash_attackspeed = 3.5
            if BoneSmashTimer: BoneSmashTimer.start()
        "bone_smash3":
            bone_smash_level = 3
            bone_smash_baseammo = max(bone_smash_baseammo, 2)
            bone_smash_damage = 12
            bone_smash_speed = 700.0
            bone_smash_attackspeed = 3.0
            if BoneSmashTimer: BoneSmashTimer.start()
        "bone_smash4":
            bone_smash_level = 4
            bone_smash_baseammo = max(bone_smash_baseammo, 3)
            bone_smash_damage = 14
            bone_smash_speed = 750.0
            bone_smash_attackspeed = 2.6
            if BoneSmashTimer: BoneSmashTimer.start()
        "mosh1":
            mosh_level = 1
            mosh_baseammo += 1
            if moshTimer:
                moshTimer.start()
            else:
                push_error("MoshTimer is null in upgrade_character for mosh1")
        "mosh2":
            mosh_level = 2
            mosh_baseammo += 1
            if moshTimer:
                moshTimer.start()
            else:
                push_error("MoshTimer is null in upgrade_character for mosh2")
        "mosh3":
            mosh_level = 3
            if moshTimer:
                moshTimer.start()
            else:
                push_error("MoshTimer is null in upgrade_character for mosh3")
        "mosh4":
            mosh_level = 4
            mosh_baseammo += 2
            mosh_attackspeed = max(0.5, mosh_attackspeed - 0.2)
            if moshTimer and moshAttackTimer:
                moshTimer.wait_time = mosh_attackspeed * (1 - spell_cooldown)
                moshAttackTimer.wait_time = mosh_attackspeed
                moshTimer.start()
            else:
                push_error("MoshTimer or MoshAttackTimer is null in upgrade_character for mosh4")
        "pentagram1":
            pentagram_level = 1
            if pentagramTimer:
                pentagramTimer.start()
            else:
                push_error("PentagramTimer is null in upgrade_character for pentagram1")
        "pentagram2":
            pentagram_level = 2
            if pentagramTimer:
                pentagramTimer.start()
            else:
                push_error("PentagramTimer is null in upgrade_character for pentagram2")
        "pentagram3":
            pentagram_level = 3
            if pentagramTimer:
                pentagramTimer.start()
            else:
                push_error("PentagramTimer is null in upgrade_character for pentagram3")
        "pentagram4":
            pentagram_level = 4
            if pentagramTimer:
                pentagramTimer.start()
            else:
                push_error("PentagramTimer is null in upgrade_character for pentagram4")
        "iceSpikes1":
            iceSpikes_level = 1
            iceSpikes_baseammo += 1
            if iceSpikesTimer:
                iceSpikesTimer.start()
            else:
                push_error("IceSpikesTimer is null in upgrade_character for iceSpikes1")
        "iceSpikes2":
            iceSpikes_level = 2
            iceSpikes_baseammo += 1
            if iceSpikesTimer:
                iceSpikesTimer.start()
            else:
                push_error("IceSpikesTimer is null in upgrade_character for iceSpikes2")
        "iceSpikes3":
            iceSpikes_level = 3
            if iceSpikesTimer:
                iceSpikesTimer.start()
            else:
                push_error("IceSpikesTimer is null in upgrade_character for iceSpikes3")
        "iceSpikes4":
            iceSpikes_level = 4
            iceSpikes_baseammo += 2
            iceSpikes_attackspeed = max(0.5, iceSpikes_attackspeed - 0.5)
            if iceSpikesTimer and iceSpikesAttackTimer:
                iceSpikesTimer.wait_time = iceSpikes_attackspeed * (1 - spell_cooldown)
                iceSpikesAttackTimer.wait_time = 0.1
                iceSpikesTimer.start()
            else:
                push_error("IceSpikesTimer or IceSpikesAttackTimer is null in upgrade_character for iceSpikes4")
        "beer1":
            beer_level = 1
            beer_baseammo += 1
            if beerTimer:
                beerTimer.start()
            else:
                push_error("BeerTimer is null in upgrade_character for beer1")
        "beer2":
            beer_level = 2
            beer_baseammo += 1
            if beerTimer:
                beerTimer.start()
            else:
                push_error("BeerTimer is null in upgrade_character for beer2")
        "beer3":
            beer_level = 3
            if beerTimer:
                beerTimer.start()
            else:
                push_error("BeerTimer is null in upgrade_character for beer3")
        "beer4":
            beer_level = 4
            beer_baseammo += 2
            beer_attackspeed = max(0.5, beer_attackspeed - 0.5)
            if beerTimer and beerAttackTimer:
                beerTimer.wait_time = beer_attackspeed * (1 - spell_cooldown)
                beerAttackTimer.wait_time = 0.1
                beerTimer.start()
            else:
                push_error("BeerTimer or BeerAttackTimer is null in upgrade_character for beer4")
        "razorpick1":
            razor_level = 1
            razor_picks_per_volley = 3
            razor_volley_delay = 0.2
            RazorTimer.wait_time = 1.5
            RazorAttackTimer.wait_time = razor_volley_delay
            if RazorTimer and RazorAttackTimer:
                RazorTimer.start()

            else:
                push_error("RazorTimer or RazorAttackTimer is null for razorpick1")
        "razorpick2":
            razor_level = 2
            razor_picks_per_volley = 4
            razor_volley_delay = 0.15
            RazorTimer.wait_time = 1.2
            RazorAttackTimer.wait_time = razor_volley_delay
            if RazorTimer and RazorAttackTimer:
                RazorTimer.start()

            else:
                push_error("RazorTimer or RazorAttackTimer is null for razorpick2")
        "razorpick3":
            razor_level = 3
            razor_picks_per_volley = 5
            razor_volley_delay = 0.1
            RazorTimer.wait_time = 1.0
            RazorAttackTimer.wait_time = razor_volley_delay
            if RazorTimer and RazorAttackTimer:
                RazorTimer.start()

            else:
                push_error("RazorTimer or RazorAttackTimer is null for razorpick3")
        "razorpick4":
            razor_level = 4
            razor_picks_per_volley = 6
            razor_volley_delay = 0.05
            RazorTimer.wait_time = 0.8
            RazorAttackTimer.wait_time = razor_volley_delay
            if RazorTimer and RazorAttackTimer:
                RazorTimer.start()

            else:
                push_error("RazorTimer or RazorAttackTimer is null for razorpick4")
        "runeaxe1":
            runeAxe_level = 1
            if RuneAxeTimer and RuneAxeAttackTimer:
                RuneAxeTimer.start()
        "runeaxe2":
            runeAxe_level = 2
            if RuneAxeTimer and RuneAxeAttackTimer:
                RuneAxeTimer.start()
        "runeaxe3":
            runeAxe_level = 3
            if RuneAxeTimer and RuneAxeAttackTimer:
                RuneAxeTimer.start()
        "runeaxe4":
            runeAxe_level = 4
            if RuneAxeTimer and RuneAxeAttackTimer:
                RuneAxeTimer.start()
        "treble1":
            treble_level = 1
            treble_baseammo = 3
            if TrebleTimer and TrebleAttackTimer:
                TrebleTimer.start()

            else:
                push_error("TrebleTimer or TrebleAttackTimer is null for treble1")
        "treble2":
            treble_level = 2
            treble_baseammo += 1
            treble_damage += 1
            if TrebleTimer and TrebleAttackTimer:
                TrebleTimer.start()

            else:
                push_error("TrebleTimer or TrebleAttackTimer is null for treble2")
        "treble3":
            treble_level = 3
            treble_baseammo += 1
            treble_speed += 50
            if TrebleTimer and TrebleAttackTimer:
                TrebleTimer.start()

            else:
                push_error("TrebleTimer or TrebleAttackTimer is null for treble3")
        "treble4":
            treble_level = 4
            treble_baseammo += 2
            treble_damage += 2
            treble_speed += 100
            if TrebleTimer and TrebleAttackTimer:
                TrebleTimer.start()

            else:
                push_error("TrebleTimer or TrebleAttackTimer is null for treble4")
        "bass1":
            bass_level = 1
            bass_baseammo = 3
            if BassTimer and BassAttackTimer:
                BassTimer.start()

            else:
                push_error("BassTimer or BassAttackTimer is null for bass1")
        "bass2":
            bass_level = 2
            bass_baseammo += 1
            bass_damage += 1
            if BassTimer and BassAttackTimer:
                BassTimer.start()

            else:
                push_error("BassTimer or BassAttackTimer is null for bass2")
        "bass3":
            bass_level = 3
            bass_baseammo += 1
            bass_speed += 50
            if BassTimer and BassAttackTimer:
                BassTimer.start()

            else:
                push_error("BassTimer or BassAttackTimer is null for bass3")
        "bass4":
            bass_level = 4
            bass_baseammo += 2
            bass_damage += 2
            bass_speed += 100
            if BassTimer and BassAttackTimer:
                BassTimer.start()

            else:
                push_error("BassTimer or BassAttackTimer is null for bass4")
        "ampwave1":
            amp_wave_level = 1
            amp_wave_baseammo = 1
            if AmpWaveTimer and AmpWaveAttackTimer:
                AmpWaveTimer.start()

            else:
                push_error("AmpWaveTimer or AmpWaveAttackTimer is null for ampwave1")
        "ampwave2":
            amp_wave_level = 2
            amp_wave_baseammo = 1
            if AmpWaveTimer and AmpWaveAttackTimer:
                AmpWaveTimer.start()

            else:
                push_error("AmpWaveTimer or AmpWaveAttackTimer is null for ampwave2")
        "ampwave3":
            amp_wave_level = 3
            amp_wave_baseammo = 1
            if AmpWaveTimer and AmpWaveAttackTimer:
                AmpWaveTimer.start()

            else:
                push_error("AmpWaveTimer or AmpWaveAttackTimer is null for ampwave3")
        "ampwave4":
            amp_wave_level = 4
            amp_wave_baseammo = 1
            if AmpWaveTimer and AmpWaveAttackTimer:
                AmpWaveTimer.start()

            else:
                push_error("AmpWaveTimer or AmpWaveAttackTimer is null for ampwave4")
        "rebellion1":
            rebellion_level = 1
            rebellion_baseammo = 1
            rebellion_attackspeed = 8.0
            if RebellionTimer and RebellionAttackTimer:
                RebellionTimer.start()
            else:
                push_error("RebellionTimer or RebellionAttackTimer is null for rebellion1")
        "rebellion2":
            rebellion_level = 2
            rebellion_baseammo = 1
            rebellion_attackspeed = 7.0
            if RebellionTimer and RebellionAttackTimer:
                RebellionTimer.start()
            else:
                push_error("RebellionTimer or RebellionAttackTimer is null for rebellion2")
        "rebellion3":
            rebellion_level = 3
            rebellion_baseammo = 1
            rebellion_attackspeed = 6.0
            if RebellionTimer and RebellionAttackTimer:
                RebellionTimer.start()
            else:
                push_error("RebellionTimer or RebellionAttackTimer is null for rebellion3")
        "rebellion4":
            rebellion_level = 4
            rebellion_baseammo = 1
            rebellion_attackspeed = 5.0
            if RebellionTimer and RebellionAttackTimer:
                RebellionTimer.start()
            else:
                push_error("RebellionTimer or RebellionAttackTimer is null for rebellion4")
        "facemelt1", "facemelt2", "facemelt3", "facemelt4":
            facemelt_level = _level_suffix(upgrade)
            facemelt_baseammo = 1
            facemelt_attackspeed = [60.0, 55.0, 50.0, 40.0][facemelt_level - 1]
            FacemeltTimer.start(facemelt_attackspeed)
        "corpse_rain1":
            corpse_rain_level = 1
            corpse_rain_baseammo = 5
            corpse_rain_attackspeed = 2.0
            corpse_rain_damage = 2
            if CorpseRainTimer and CorpseRainAttackTimer:
                CorpseRainTimer.start()

            else:
                push_error("CorpseRainTimer or CorpseRainAttackTimer is null for corpse_rain1")
        "corpse_rain2":
            corpse_rain_level = 2
            corpse_rain_baseammo = 5
            corpse_rain_attackspeed = 1.8
            corpse_rain_damage = 3
            if CorpseRainTimer and CorpseRainAttackTimer:
                CorpseRainTimer.wait_time = corpse_rain_attackspeed * (1 - spell_cooldown)
                CorpseRainTimer.start()

            else:
                push_error("CorpseRainTimer or CorpseRainAttackTimer is null for corpse_rain2")
        "corpse_rain3":
            corpse_rain_level = 3
            corpse_rain_baseammo = 5
            corpse_rain_attackspeed = 1.6
            corpse_rain_damage = 4
            if CorpseRainTimer and CorpseRainAttackTimer:
                CorpseRainTimer.wait_time = corpse_rain_attackspeed * (1 - spell_cooldown)
                CorpseRainTimer.start()

            else:
                push_error("CorpseRainTimer or CorpseRainAttackTimer is null for corpse_rain3")
        "corpse_rain4":
            corpse_rain_level = 4
            corpse_rain_baseammo = 5
            corpse_rain_attackspeed = 1.4
            corpse_rain_damage = 6
            if CorpseRainTimer and CorpseRainAttackTimer:
                CorpseRainTimer.wait_time = corpse_rain_attackspeed * (1 - spell_cooldown)
                CorpseRainTimer.start()

            else:
                push_error("CorpseRainTimer or CorpseRainAttackTimer is null for corpse_rain4")
        "galdr1":
            galdr_level = 1
            if galdr_node == null and galdr_chant_scene:
                galdr_node = galdr_chant_scene.instantiate()
                if galdr_node:
                    if galdr_node.has_method("set_level"):
                        galdr_node.call("set_level", 1)
                    else:
                        galdr_node.level = 1
                    add_child(galdr_node)
            elif galdr_node:
                if galdr_node.has_method("set_level"):
                    galdr_node.call("set_level", 1)
                else:
                    galdr_node.level = 1
        "galdr2":
            galdr_level = 2
            if galdr_node == null and galdr_chant_scene:
                galdr_node = galdr_chant_scene.instantiate()
                if galdr_node:
                    if galdr_node.has_method("set_level"):
                        galdr_node.call("set_level", 2)
                    else:
                        galdr_node.level = 2
                    add_child(galdr_node)
            elif galdr_node:
                if galdr_node.has_method("set_level"):
                    galdr_node.call("set_level", 2)
                else:
                    galdr_node.level = 2
        "galdr3":
            galdr_level = 3
            if galdr_node == null and galdr_chant_scene:
                galdr_node = galdr_chant_scene.instantiate()
                if galdr_node:
                    if galdr_node.has_method("set_level"):
                        galdr_node.call("set_level", 3)
                    else:
                        galdr_node.level = 3
                    add_child(galdr_node)
            elif galdr_node:
                if galdr_node.has_method("set_level"):
                    galdr_node.call("set_level", 3)
                else:
                    galdr_node.level = 3
        "galdr4":
            galdr_level = 4
            if galdr_node == null and galdr_chant_scene:
                galdr_node = galdr_chant_scene.instantiate()
                if galdr_node:
                    if galdr_node.has_method("set_level"):
                        galdr_node.call("set_level", 4)
                    else:
                        galdr_node.level = 4
                    add_child(galdr_node)
            elif galdr_node:
                if galdr_node.has_method("set_level"):
                    galdr_node.call("set_level", 4)
                else:
                    galdr_node.level = 4
        "galdr5":
            galdr_level = 5
            if galdr_node == null and galdr_chant_scene:
                galdr_node = galdr_chant_scene.instantiate()
                if galdr_node:
                    if galdr_node.has_method("set_level"):
                        galdr_node.call("set_level", 5)
                    else:
                        galdr_node.level = 5
                    add_child(galdr_node)
            elif galdr_node:
                if galdr_node.has_method("set_level"):
                    galdr_node.call("set_level", 5)
                else:
                    galdr_node.level = 5
        "power_chord1", "power_chord2", "power_chord3", "power_chord4", "power_chord5":
            damage_multiplier += 0.1
        "shred_drive1", "shred_drive2", "shred_drive3", "shred_drive4", "shred_drive5":
            projectile_speed_multiplier += 0.1
        "resonance_pedal1", "resonance_pedal2", "resonance_pedal3", "resonance_pedal4", "resonance_pedal5":
            effect_duration_multiplier += 0.1
        "stage_magnet1", "stage_magnet2", "stage_magnet3", "stage_magnet4", "stage_magnet5":
            pickup_radius_bonus += 20.0
            _update_pickup_radius()
        "blood_oath1", "blood_oath2", "blood_oath3", "blood_oath4", "blood_oath5":
            hp_regen_per_sec += 0.2
        "xp_booster1", "xp_booster2", "xp_booster3", "xp_booster4", "xp_booster5":
            xp_multiplier += 0.1
        "iron_will1", "iron_will2", "iron_will3", "iron_will4", "iron_will5":
            maxhp = int(round(maxhp * 1.2))
            hp = min(hp, maxhp)
        "armor1", "armor2", "armor3", "armor4":
            armor += 1
        "speed1", "speed2", "speed3", "speed4":
            movement_speed += 20.0
        "tome1", "tome2", "tome3", "tome4":
            spell_size += 0.1
        "scroll1", "scroll2", "scroll3", "scroll4":
            spell_cooldown += 0.05
        "ring1", "ring2":
            additional_attacks += 1
        "food":
            hp += 20
            hp = clamp(hp, 0, maxhp)

    adjust_gui_collection(upgrade)
    if editing:
        collected_upgrades.append(upgrade)
        return
    attack()
    _clear_choices()
    if upgrade != "food":
        collected_upgrades.append(upgrade)
    levelPanel.visible = false
    levelPanel.offset_left = 800.0
    levelPanel.offset_top = 50.0
    get_tree().paused = false
    attack()
    calculate_experience(0)



func _base_name(src: String) -> String:
    var b: = src
    while b.length() > 0:
        var last_idx = b.length() - 1
        var ch = b.substr(last_idx, 1)
        if ch >= "0" and ch <= "9":
            b = b.substr(0, last_idx)
        else:
            break
    return b

func _level_suffix(src: String) -> int:
    var digits: = ""
    for i in range(src.length() - 1, -1, -1):
        var ch: = src.substr(i, 1)
        if ch >= "0" and ch <= "9":
            digits = ch + digits
        else:
            break
    if digits == "":
        return 0
    return int(digits)



func _try_update_container(container: Node, base: String, upgrade: String) -> bool:
    for child in container.get_children():
        var u = null
        if child and child.has_method("get"):
            u = child.get("upgrade")
        if u != null and _base_name(u) == base:

            if child.has_method("set_upgrade"):
                child.set_upgrade(upgrade)
            else:
                child.set("upgrade", upgrade)
            return true
    return false



func _owned_bases_count(container: Node) -> int:
    var owned: = {}
    for child in container.get_children():
        var u = null
        if child and child.has_method("get"):
            u = child.get("upgrade")
        if u != null:
            owned[_base_name(u)] = true
    return owned.keys().size()


func get_random_item():
    var dblist = []


    var owned_weapon_bases: = {}
    var owned_upgrade_bases: = {}
    for u in collected_upgrades:
        if UpgradeDb.UPGRADES.has(u):
            var t = UpgradeDb.UPGRADES[u]["type"]
            var base = _base_name(u)
            if t == "weapon":
                owned_weapon_bases[base] = true
            elif t == "upgrade":
                owned_upgrade_bases[base] = true

    var weapon_count = owned_weapon_bases.keys().size() - ascensions.union_count()
    var upgrade_count = owned_upgrade_bases.keys().size()

    for i in UpgradeDb.UPGRADES:
        if silent_run and UpgradeDb.UPGRADES[i].type=="weapon": continue
        if i in avoid or (not banned.is_empty() and banned.has(_base_name(i))):
            continue
        if i in collected_upgrades:
            pass
        elif i in upgrade_options:
            pass
        elif UpgradeDb.UPGRADES[i]["type"] == "item":
            pass
        elif UpgradeDb.UPGRADES[i]["prerequisite"].size() > 0:
            var to_add = true
            for n in UpgradeDb.UPGRADES[i]["prerequisite"]:
                if not n in collected_upgrades:
                    to_add = false
            if to_add:

                var typ = UpgradeDb.UPGRADES[i]["type"]
                var base = _base_name(i)
                if typ == "weapon" and not owned_weapon_bases.has(base) and weapon_count >= 6:
                    pass
                elif typ == "upgrade" and not owned_upgrade_bases.has(base) and upgrade_count >= 6:
                    pass
                else:
                    dblist.append(i)
        else:
            var typ2 = UpgradeDb.UPGRADES[i]["type"]
            var base2 = _base_name(i)
            if typ2 == "weapon" and not owned_weapon_bases.has(base2) and weapon_count >= 6:
                pass
            elif typ2 == "upgrade" and not owned_upgrade_bases.has(base2) and upgrade_count >= 6:
                pass
            else:
                dblist.append(i)

    if dblist.size() > 0:
        var randomitem = dblist.pick_random()
        upgrade_options.append(randomitem)
        return randomitem
    else:
        return null

func debug_add_full_upgrade(base: String, kind: String) -> void :
    Global.practice()
    if not UpgradeDb or not UpgradeDb.UPGRADES:
        return
    var owned_weapon_bases: = {}
    var owned_upgrade_bases: = {}
    for u in collected_upgrades:
        if UpgradeDb.UPGRADES.has(u):
            var typ: String = String(UpgradeDb.UPGRADES[u].get("type", ""))
            var b: = _base_name(u)
            if typ == "weapon":
                owned_weapon_bases[b] = true
            elif typ == "upgrade":
                owned_upgrade_bases[b] = true
    if kind == "weapon" and not owned_weapon_bases.has(base) and owned_weapon_bases.keys().size() - ascensions.union_count() >= 6:
        return
    if kind == "upgrade" and not owned_upgrade_bases.has(base) and owned_upgrade_bases.keys().size() >= 6:
        return
    var chain: Array = []
    for key in UpgradeDb.UPGRADES.keys():
        var data: Dictionary = UpgradeDb.UPGRADES[key]
        var t: String = String(data.get("type", ""))
        if t != kind:
            continue
        if _base_name(key) != base:
            continue
        chain.append(key)
    if chain.is_empty():
        return
    chain.sort_custom( func(a, b):
        return _level_suffix(a) < _level_suffix(b)
    )
    var owned_level: = 0
    for u in collected_upgrades:
        if _base_name(u) == base:
            owned_level = max(owned_level, _level_suffix(u))
    for entry in chain:
        var lvl: = _level_suffix(entry)
        if lvl > owned_level:
            upgrade_character(entry)
            owned_level = lvl


func change_time(argtime = 0):
    Global.career.tick(int(argtime))
    time = argtime
    var get_m = int(time / 60.0)
    var get_s = time % 60
    if get_m < 10:
        get_m = str(0, get_m)
    if get_s < 10:
        get_s = str(0, get_s)
    lblTimer.text = str(get_m, ":", get_s)


func adjust_gui_collection(upgrade):
    var get_type = UpgradeDb.UPGRADES[upgrade]["type"]
    if get_type == "item":
        return

    var base = _base_name(upgrade)

    if get_type == "weapon":

        if _try_update_container(collectedWeapons, base, upgrade):
            return

        if _owned_bases_count(collectedWeapons) >= 6:
            return
        var new_item = itemContainer.instantiate()
        collectedWeapons.add_child(new_item)
        if new_item.has_method("set_upgrade"):
            new_item.set_upgrade(upgrade)
        return

    if get_type == "upgrade":
        if _try_update_container(collectedUpgrades, base, upgrade):
            return

        if _owned_bases_count(collectedUpgrades) >= 6:
            return
        var new_item2 = itemContainer.instantiate()
        collectedUpgrades.add_child(new_item2)
        if new_item2.has_method("set_upgrade"):
            new_item2.set_upgrade(upgrade)


func death():
    if guitars and guitars.encore():
        return

    await get_tree().create_timer(0.1).timeout
    # Only the boss death signal grants victory, even at the time limit.
    if not Global.career.data.run.is_empty():
        Global.career.finish("loss")
        deathPanel.visible = true
        get_tree().paused = true
        var tween = deathPanel.create_tween()
        tween.tween_property(deathPanel, "offset_left", 230.0, 3.0).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
        tween.parallel().tween_property(deathPanel, "offset_top", 50.0, 3.0)
        tween.play()
        lblResult.text = "You Lose"
        sndLose.play()



func _on_spawner_changetime(_time: int):
    Global.career.tick(_time)
    if _time == 1180:
        var enemies = get_tree().get_nodes_in_group("enemy")
        for enemy in enemies:
            if enemy.has_signal("boss_defeated") and not enemy.boss_defeated.is_connected(_on_boss_defeated):
                enemy.boss_defeated.connect(_on_boss_defeated)



func _on_boss_defeated():
    if Global.career.data.run.is_empty():
        return
    Global.career.finish("win")

    if deathPanel:
        deathPanel.visible = true
        get_tree().paused = true
        var tween = deathPanel.create_tween()
        tween.tween_property(deathPanel, "offset_left", 230.0, 3.0).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
        tween.parallel().tween_property(deathPanel, "offset_top", 50.0, 3.0)
        tween.play()
        lblResult.text = "You Win"
        sndVictory.play()
        _play_voice("outro")

    else:
        push_error("DeathPanel is null in _on_boss_defeated!")


func _on_btn_menu_click_end():
    get_tree().paused = false

    process_mode = Node.PROCESS_MODE_DISABLED
    Global.return_home(true)


func _on_RazorTimer_timeout() -> void :

    if razor_level == 0:
        return


    razor_ammo = razor_picks_per_volley


    var volley_waits = {
        1: 1.0, 
        2: 0.9, 
        3: 0.8, 
        4: 0.7
    }
    RazorTimer.wait_time = volley_waits[razor_level]


    RazorAttackTimer.wait_time = 0.1


    RazorAttackTimer.start()

func _on_RazorAttackTimer_timeout() -> void :

    if razor_ammo <= 0 or shot_budget.available("razor_pick") <= 0:
        razor_ammo = 0
        RazorAttackTimer.stop()
        return


    var shot_index = razor_picks_per_volley - razor_ammo


    var pick = RazorPickScene.instantiate() as Area2D
    pick.camera_path = camera2d.get_path()


    match razor_level:
        1:
            pick.damage = 2
            pick.pierce_count = 1
        2:
            pick.damage = 3
            pick.pierce_count = 1
        3:
            pick.damage = 4
            pick.pierce_count = 2
        4:
            pick.damage = 5
            pick.pierce_count = 3


    var base_dir = last_movement.normalized()
    var spread_degrees = 8
    var total = mini(max(razor_picks_per_volley + additional_attacks - 1, 1), MAX_RAZOR_AMMO)
    var t = float(shot_index) / total
    var angle_offset = deg_to_rad( - spread_degrees / 2.0 + t * spread_degrees)
    var shot_dir = base_dir.rotated(angle_offset)

    var perp = Vector2( - base_dir.y, base_dir.x)
    var distances = [-8, 0, 8]
    var idx = shot_index % distances.size()
    var spawn_pos = global_position + perp * distances[idx]


    get_tree().current_scene.add_child(pick)
    pick.global_position = spawn_pos
    pick.level = razor_level
    pick.initialize(shot_dir, shot_index)


    razor_ammo -= 1
    if razor_ammo <= 0:
        RazorAttackTimer.stop()

func _on_RuneAxeTimer_timeout() -> void :

    runeAxe_slices = runeAxe_level


    RuneAxeTimer.wait_time = 1.5
    RuneAxeTimer.start()


    RuneAxeAttackTimer.wait_time = runeAxe_volley_delay
    RuneAxeAttackTimer.start()

func _on_RuneAxeAttackTimer_timeout() -> void :
    if runeAxe_slices <= 0:
        RuneAxeAttackTimer.stop()
        return


    var slice = runeAxe_scene.instantiate() as RuneAxeSlice
    add_child(slice)
    slice.position = AXE_SPAWN_OFFSET
    slice.damage = 2 + runeAxe_level


    var swings_done = runeAxe_level - runeAxe_slices + 1


    var dir = RuneAxeSlice.SwingDir.RIGHT if (swings_done % 2) == 1 else RuneAxeSlice.SwingDir.LEFT

    slice.start_swing(dir)

    runeAxe_slices -= 1


func _on_TrebleTimer_timeout() -> void :
    if treble_level == 0:
        return
    treble_ammo = mini(treble_baseammo + additional_attacks, MAX_TREBLE_AMMO)

    TrebleAttackTimer.start()


func _on_TrebleAttackTimer_timeout() -> void :
    if shot_budget.available("treble") <= 0:
        treble_ammo = 0
        TrebleAttackTimer.stop()
        return
    if treble_ammo > 0:
        var treble_attack = treble_scene.instantiate()
        treble_attack.camera_path = camera2d.get_path()
        treble_attack.level = treble_level
        treble_attack.damage = treble_damage
        treble_attack.speed = treble_speed
        treble_attack.global_position = global_position
        get_tree().current_scene.add_child(treble_attack)
        treble_ammo -= 1

        if treble_ammo > 0:
            TrebleAttackTimer.start()
        else:
            TrebleAttackTimer.stop()
    else:
        TrebleAttackTimer.stop()



func _on_BassTimer_timeout() -> void :
    if bass_level == 0:
        return
    bass_ammo = mini(bass_baseammo + additional_attacks, MAX_BASS_AMMO)

    BassAttackTimer.start()


func _on_BassAttackTimer_timeout() -> void :
    if shot_budget.available("bass") <= 0:
        bass_ammo = 0
        BassAttackTimer.stop()
        return
    if bass_ammo > 0:
        var bass_attack = bass_scene.instantiate()
        bass_attack.camera_path = camera2d.get_path()
        bass_attack.level = bass_level
        bass_attack.damage = bass_damage
        bass_attack.speed = bass_speed
        bass_attack.global_position = global_position
        get_tree().current_scene.add_child(bass_attack)
        bass_ammo -= 1

        if bass_ammo > 0:
            BassAttackTimer.start()
        else:
            BassAttackTimer.stop()
    else:
        BassAttackTimer.stop()



func _on_AmpWaveTimer_timeout() -> void :
    if amp_wave_level == 0:
        return
    amp_wave_ammo = amp_wave_baseammo
    AmpWaveAttackTimer.start()


func _on_AmpWaveAttackTimer_timeout() -> void :
    if shot_budget.available("amp_wave") <= 0:
        amp_wave_ammo = 0
        AmpWaveAttackTimer.stop()
        return
    if amp_wave_ammo > 0:
        var amp_wave_attack = amp_wave_scene.instantiate()
        amp_wave_attack.global_position = global_position
        amp_wave_attack.level = amp_wave_level
        get_parent().add_child(amp_wave_attack)
        amp_wave_ammo -= 1

        if amp_wave_ammo > 0:
            AmpWaveAttackTimer.start()
        else:
            AmpWaveAttackTimer.stop()

func _on_RebellionTimer_timeout() -> void :
    if rebellion_level == 0:
        return
    rebellion_ammo = rebellion_baseammo
    RebellionAttackTimer.start()

func _on_RebellionAttackTimer_timeout() -> void :
    if shot_budget.available("rebellion") <= 0:
        rebellion_ammo = 0
        RebellionAttackTimer.stop()
        return
    if rebellion_ammo > 0:
        var reb = rebellion_scene.instantiate()
        reb.level = rebellion_level
        reb.global_position = global_position
        get_parent().add_child(reb)
        rebellion_ammo -= 1
        if rebellion_ammo > 0:
            RebellionAttackTimer.start()
        else:
            RebellionAttackTimer.stop()

func _on_FacemeltTimer_timeout() -> void :
    if facemelt_level == 0:
        return
    facemelt_ammo = facemelt_baseammo
    if FacemeltAttackTimer:
        FacemeltAttackTimer.start()

func _on_FacemeltAttackTimer_timeout() -> void:
    FacemeltAttackTimer.stop()
    if facemelt_ammo > 0:
        facemelt_ammo = 0
        _cast_facemelt()

func _cast_facemelt() -> void:
    var effect := facemelt_scene.instantiate()
    add_child(effect)
    effect.call("trigger", self, maxi(1, facemelt_level))

func _on_bomb_banger_timer_timeout() -> void :
    bomb_banger_ammo = bomb_banger_baseammo
    BombBangerAttackTimer.start()

func _cap_bomb_bangers(max_allowed: int) -> void :
    if max_allowed <= 0:
        return
    var bombs = get_tree().get_nodes_in_group("bomb_banger")
    var active: Array = []
    for b in bombs:
        if b == null:
            continue
        var exploded = b.get("has_exploded")
        if exploded == true:
            continue
        active.append(b)
    if active.size() < max_allowed:
        return

    var oldest = active[0]
    var oldest_t = int(oldest.get("spawned_at_msec") if oldest.get("spawned_at_msec") != null else 0)
    for b in active:
        var t = b.get("spawned_at_msec")
        var ti = int(t) if t != null else 0
        if ti < oldest_t:
            oldest = b
            oldest_t = ti
    if oldest and oldest.has_method("force_explode"):
        oldest.force_explode()
    elif oldest and oldest.has_method("_trigger_explosion"):
        oldest.call("_trigger_explosion")

func _on_bomb_banger_attack_timer_timeout() -> void :
    if bomb_banger_ammo <= 0:
        BombBangerAttackTimer.stop()
        return


    _cap_bomb_bangers(bomb_banger_baseammo)

    var bomb = bomb_banger_scene.instantiate()
    bomb.global_position = global_position
    bomb.level = bomb_banger_level
    get_parent().add_child(bomb)

    bomb_banger_ammo -= 1



func _on_bone_smash_timer_timeout() -> void :
    bone_smash_ammo = mini(bone_smash_baseammo + additional_attacks, MAX_BONE_SMASH_AMMO)
    BoneSmashAttackTimer.start()

func _on_bone_smash_attack_timer_timeout() -> void :
    if bone_smash_ammo <= 0 or shot_budget.available("bone_smash") <= 0:
        bone_smash_ammo = 0
        BoneSmashAttackTimer.stop()
        return

    var target = _pick_enemy_pos_in_view_or_fallback()

    var smash = bone_smash_scene.instantiate()

    var viewport: = get_viewport()
    var view_size: Vector2 = viewport.get_visible_rect().size if viewport else get_viewport_rect().size
    var cam: Camera2D = camera2d if camera2d else (viewport.get_camera_2d() if viewport else null)
    var top_y: float = target.y - 420.0
    if cam:
        var zoomed: = view_size * cam.zoom
        top_y = max(top_y, cam.global_position.y - zoomed.y * 0.5 + 10.0)
    smash.global_position = Vector2(target.x, top_y)
    smash.target_position = target
    smash.level = bone_smash_level
    smash.damage = bone_smash_damage
    smash.speed = bone_smash_speed
    get_parent().add_child(smash)

    bone_smash_ammo -= 1

func _on_CorpseRainTimer_timeout() -> void :
    if corpse_rain_level == 0:
        return
    corpse_rain_ammo = mini(corpse_rain_baseammo + additional_attacks, MAX_CORPSE_RAIN_AMMO)

    CorpseRainAttackTimer.start()

func _on_CorpseRainAttackTimer_timeout() -> void :
    if shot_budget.available("corpse_rain") <= 0:
        corpse_rain_ammo = 0
        CorpseRainAttackTimer.stop()
        return
    if corpse_rain_ammo > 0:
        var sprite_types = ["head", "arm", "foot", "torso", "hand"]
        var sprite_type = sprite_types[corpse_rain_ammo - 1] if corpse_rain_ammo <= 5 else sprite_types[randi() % 5]
        var corpse_rain_attack = corpse_rain_scene.instantiate()
        corpse_rain_attack.sprite_type = sprite_type
        corpse_rain_attack.level = corpse_rain_level
        corpse_rain_attack.damage = corpse_rain_damage


        var bounds := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
        corpse_rain_attack.global_position = Vector2(randf_range(bounds.position.x, bounds.end.x), bounds.position.y - 50.0)
        get_parent().add_child(corpse_rain_attack)
        corpse_rain_ammo -= 1

        if corpse_rain_ammo > 0:
            CorpseRainAttackTimer.start()
        else:
            CorpseRainAttackTimer.stop()
    else:
        CorpseRainAttackTimer.stop()

func _ensure_timer(existing, timer_name: String, wait_time: float, timeout_cb: Callable) -> Timer:
    var t: Timer = existing
    if t == null:
        t = get_node_or_null(timer_name) as Timer
    if t == null:
        t = Timer.new()
        t.name = timer_name
        add_child(t)
    t.one_shot = false
    t.autostart = false
    t.wait_time = wait_time
    if not t.is_connected("timeout", timeout_cb):
        t.connect("timeout", timeout_cb)
    return t
