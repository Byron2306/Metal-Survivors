extends CharacterBody2D
# Defensive
var armor: int = 0

# ═══════════════════════════════════════════════════════════════════════════════
# WEAPON PROJECTILE CAPS - Prevent screen-filling spam
# ═══════════════════════════════════════════════════════════════════════════════
const MAX_ICESPEAR_AMMO: int = 4       # Ice Spear volley cap
const MAX_TORNADO_AMMO: int = 4        # Flame Skull
const MAX_ICESPIKES_AMMO: int = 3      # Ice Spikes zones per cast
const MAX_ACTIVE_ICE_SPIKE_ZONES: int = 10  # Hard cap to prevent screen fill
const MAX_BEER_AMMO: int = 4           # Beer bottles
const MAX_CORPSE_RAIN_AMMO: int = 6    # Corpse Rain
const MAX_MOSH_AMMO: int = 4           # Mosh balls
const MAX_JAVELIN_AMMO: int = 4        # Devil Horns
const MAX_METALSPIKE_AMMO: int = 6     # Metal Spikes
const MAX_TREBLE_AMMO: int = 5         # Treble notes
const MAX_BASS_AMMO: int = 5           # Bass notes
const MAX_BONE_SMASH_AMMO: int = 4     # Bone Smash
const MAX_RAZOR_AMMO: int = 6          # Razor picks

# Mobility
var movement_speed: float = 60.0

# Damage scaling (Power Chord, etc.)
var damage_multiplier: float = 1.0
# Experience boost (additive multiplier)
var xp_multiplier: float = 1.0

# Spell modifiers
var spell_size: float = 0.0        # Tome (+10% each)
var spell_cooldown: float = 0.0    # Scroll (+5% each)

# Multi-attack passive (Ring)
var additional_attacks: int = 0
var base_grab_radius: float = 0.0
# Healing
var hp: int = 80
var maxhp: int = 80
var last_movement = Vector2.UP
var time = 0
var _cheat_buffer := ""
var character_max_frames: int = 5  # Default max frame index for sprite animation

# Doom boss fear status (phase 3): freeze movement + purple haze
var _fear_active: bool = false
var _fear_token: int = 0
const FEAR_TINT := Color(0.75, 0.35, 1.0, 1.0)
var _fear_base_sprite_pos: Vector2 = Vector2.ZERO
var _fear_shiver_t: float = 0.0

# Folk boss poison status (phase 1): light green haze + damage over time
var _poison_active: bool = false
var _poison_token: int = 0
const POISON_TINT := Color(0.55, 1.0, 0.55, 1.0)

# Prog boss confusion status (phase 3): reversed controls + purple tint
var _confusion_active: bool = false
var _confusion_token: int = 0
const CONFUSION_TINT := Color(0.6, 0.4, 0.9, 1.0)

# Indus boss weapon disable status (phase 3): disables one weapon
var _weapon_disabled: bool = false
var _disabled_weapon_key: String = ""
var _weapon_disable_token: int = 0

var experience: int = 0
var collected_experience: int = 0
var experience_level: int = 1

# Early XP dampener: slows early leveling so minute 1-5 isn't a power-level sprint.
const EARLY_XP_MULT_START: float = 0.15
const EARLY_XP_MULT_RAMP_SEC: float = 720.0  # ramp back to 1.0 by ~12 minutes


# ─────────────────────────────────────────────
# PASSIVE / META MODIFIERS (GLOBAL)
# ─────────────────────────────────────────────

# Projectile & attack tempo
var projectile_speed_multiplier: float = 1.0

# Effect duration scaling (auras, ground effects, DOTs)
var effect_duration_multiplier: float = 1.0

# Pickup / magnet radius bonus (additive)
var pickup_radius_bonus: float = 0.0

# Luck: influences whether Level Up offers a 4th option.
# Stored as a 0..1 probability (25% = 0.25).
# - base luck comes from meta progression (permanent)
# - run luck is from in-level pickups (resets each run)
var luck_base: float = 0.25
var luck_run_bonus: float = 0.0

# Crit: chance is a probability (0..1). Damage is a total multiplier (e.g. 1.5 = 150%).
# We intentionally keep crit chance modest and only scale crit damage via meta progression
# to avoid runaway “one-shot” balance.
var crit_chance: float = 0.05
var crit_damage_multiplier: float = 1.5

const CRIT_CHANCE_CAP: float = 0.35
const CRIT_DAMAGE_MULT_MIN: float = 1.25
const CRIT_DAMAGE_MULT_CAP: float = 2.0

func get_effective_crit_chance() -> float:
	return clampf(crit_chance, 0.0, CRIT_CHANCE_CAP)

func get_effective_crit_damage_multiplier() -> float:
	return clampf(crit_damage_multiplier, CRIT_DAMAGE_MULT_MIN, CRIT_DAMAGE_MULT_CAP)

func add_run_luck(amount: float) -> void:
	luck_run_bonus = clampf(luck_run_bonus + amount, 0.0, 1.0)

func get_effective_luck() -> float:
	return clampf(luck_base + luck_run_bonus, 0.0, 1.0)

func get_effective_xp_multiplier() -> float:
	# Mirrors calculate_experience() so the debug HUD can display the real effective XP.
	var early_xp_t: float = clamp(float(time) / EARLY_XP_MULT_RAMP_SEC, 0.0, 1.0)
	var early_xp_mult: float = lerpf(EARLY_XP_MULT_START, 1.0, early_xp_t)
	return xp_multiplier * early_xp_mult

func get_current_xp_drop_chance() -> float:
	# Mirrors Enemy/enemy.gd XP gem drop ramp (bosses always drop).
	const XP_DROP_CHANCE_EARLY: float = 0.35
	const XP_DROP_CHANCE_LATE: float = 0.92
	const XP_DROP_RAMP_SEC: float = 720.0
	var p: float = clamp(float(time) / XP_DROP_RAMP_SEC, 0.0, 1.0)
	return lerpf(XP_DROP_CHANCE_EARLY, XP_DROP_CHANCE_LATE, p)

func get_active_enemy_count() -> int:
	var tree := get_tree()
	if tree == null:
		return 0
	return tree.get_nodes_in_group("enemy").size()

# ─────────────────────────────────────────────
# Debug HUD (pacing / balance instrumentation)
# ─────────────────────────────────────────────
const DEBUG_HUD_ENABLED: bool = true

# Optional: write debug HUD snapshots to disk so you can compare runs.
# Output path: user://debug/run_telemetry_YYYY-MM-DD_HH-MM-SS.csv
const DEBUG_LOG_ENABLED: bool = true
const DEBUG_LOG_INTERVAL_SEC: float = 1.0
const DEBUG_LOG_DIR: String = "user://debug"
var _debug_hud_layer: CanvasLayer = null
var _debug_hud_label: Label = null
var _debug_hud_accum: float = 0.0

var _debug_log_accum: float = 0.0
var _debug_log_file: FileAccess = null
var _debug_log_path: String = ""

# Health telemetry
var _debug_hp_damage_taken_total: int = 0
var _debug_hp_heal_total: int = 0
var _debug_hp_regen_total: int = 0

# Combat telemetry from PauseMenu (damage dealt)
var _debug_last_total_damage: int = 0
var _debug_last_damage_sample_t: float = 0.0
var _debug_dps: float = 0.0

func _setup_debug_hud() -> void:
	if not DEBUG_HUD_ENABLED:
		return
	if _debug_hud_layer != null:
		return
	_debug_hud_layer = CanvasLayer.new()
	_debug_hud_layer.layer = 200
	_debug_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_debug_hud_layer)

	_debug_hud_label = Label.new()
	_debug_hud_label.process_mode = Node.PROCESS_MODE_ALWAYS
	_debug_hud_label.text = ""
	_debug_hud_label.position = Vector2(10, 10)
	_debug_hud_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	_debug_hud_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_debug_hud_label.add_theme_constant_override("outline_size", 4)
	_debug_hud_label.add_theme_font_size_override("font_size", 14)
	if METAL_FONT:
		_debug_hud_label.add_theme_font_override("font", METAL_FONT)
	_debug_hud_layer.add_child(_debug_hud_label)
	_debug_open_log_file()

func _debug_open_log_file() -> void:
	if not DEBUG_LOG_ENABLED:
		return
	if _debug_log_file != null:
		return
	# Ensure folder exists.
	var dir := DirAccess.open("user://")
	if dir != null:
		# DEBUG_LOG_DIR is user://debug
		dir.make_dir_recursive("debug")
	var stamp := "run_telemetry"
	# Godot 4: Time.get_datetime_string_from_system
	stamp = "run_telemetry_" + String(Time.get_datetime_string_from_system()).replace(":", "-").replace(" ", "_")
	_debug_log_path = DEBUG_LOG_DIR.path_join(stamp + ".csv")
	_debug_log_file = FileAccess.open(_debug_log_path, FileAccess.WRITE)
	if _debug_log_file == null:
		_debug_log_path = ""
		return
	_debug_log_file.store_line("t_sec,mmss,level,hp,maxhp,dmg_taken_total,heal_total,regen_total,xp_mult,enemy_count,xp_drop,crit_chance,crit_dmg,total_damage_dealt,dps,top_weapon,top_weapon_damage")
	_debug_log_file.flush()

func _debug_close_log_file() -> void:
	if _debug_log_file != null:
		_debug_log_file.flush()
		_debug_log_file = null
		_debug_log_path = ""

func _debug_get_total_damage_dealt() -> int:
	var stats := get_node_or_null("/root/PauseMenu")
	if stats != null and stats.has_method("get_total_damage_dealt"):
		return int(stats.call("get_total_damage_dealt"))
	return 0

func _debug_get_top_weapon() -> Dictionary:
	var stats := get_node_or_null("/root/PauseMenu")
	if stats == null or not stats.has_method("get_weapon_damage"):
		return {"name": "", "damage": 0}
	var dmg_dict: Dictionary = stats.call("get_weapon_damage")
	var best_name: String = ""
	var best_damage: int = 0
	for k in dmg_dict.keys():
		var dmg: int = int(dmg_dict.get(k, 0))
		if dmg > best_damage:
			best_damage = dmg
			best_name = String(k)
	return {"name": best_name, "damage": best_damage}

func _debug_tick_combat_dps() -> void:
	# Sample once per second using the player's run time counter.
	var total := _debug_get_total_damage_dealt()
	var t := float(time)
	if _debug_last_damage_sample_t <= 0.0:
		_debug_last_damage_sample_t = t
		_debug_last_total_damage = total
		_debug_dps = 0.0
		return
	var dt := maxf(t - _debug_last_damage_sample_t, 0.0001)
	var dd := float(total - _debug_last_total_damage)
	_debug_dps = maxf(dd / dt, 0.0)
	_debug_last_damage_sample_t = t
	_debug_last_total_damage = total

func _update_debug_hud(delta: float) -> void:
	if not DEBUG_HUD_ENABLED or _debug_hud_label == null:
		return
	_debug_hud_accum += delta
	if _debug_hud_accum < 0.25:
		return
	_debug_hud_accum = 0.0

	var do_log: bool = false
	_debug_log_accum += 0.25
	if _debug_log_accum >= DEBUG_LOG_INTERVAL_SEC:
		_debug_log_accum = 0.0
		do_log = true
		_debug_tick_combat_dps()

	var mm: int = int(time / 60)
	var ss: int = int(time % 60)
	var time_str: String = "%02d:%02d" % [mm, ss]
	var xp_mult: float = get_effective_xp_multiplier()
	var enemy_count: int = get_active_enemy_count()
	var drop_chance: float = get_current_xp_drop_chance()
	var cc: float = get_effective_crit_chance()
	var cd: float = get_effective_crit_damage_multiplier()
	var hp_str := "%d/%d" % [hp, maxhp]
	var top := _debug_get_top_weapon()
	var top_name: String = String(top.get("name", ""))
	var top_dmg: int = int(top.get("damage", 0))
	var total_dmg: int = _debug_get_total_damage_dealt()

	_debug_hud_label.text = "t=%s  lvl=%d  HP=%s\nXP mult=%.2f  enemies=%d  XP drop=%.0f%%\nCrit=%.0f%%  CritDmg=%.0f%%\nHP dmg=%d  heal=%d (regen=%d)\nDMG=%d  DPS=%.0f  Top=%s (%d)" % [
		time_str,
		experience_level,
		hp_str,
		xp_mult,
		enemy_count,
		drop_chance * 100.0,
		cc * 100.0,
		cd * 100.0,
		_debug_hp_damage_taken_total,
		_debug_hp_heal_total,
		_debug_hp_regen_total,
		total_dmg,
		_debug_dps,
		top_name,
		top_dmg,
	]

	if do_log:
		_debug_log_snapshot(time_str, xp_mult, enemy_count, drop_chance, cc, cd, total_dmg, top_name, top_dmg)

func _debug_log_snapshot(time_str: String, xp_mult: float, enemy_count: int, drop_chance: float, cc: float, cd: float, total_dmg: int, top_name: String, top_dmg: int) -> void:
	if not DEBUG_LOG_ENABLED:
		return
	if _debug_log_file == null:
		return
	_debug_log_file.store_line("%d,%s,%d,%d,%d,%d,%d,%d,%.3f,%d,%.3f,%.4f,%.3f,%d,%.2f,%s,%d" % [
		int(time),
		time_str,
		int(experience_level),
		int(hp),
		int(maxhp),
		int(_debug_hp_damage_taken_total),
		int(_debug_hp_heal_total),
		int(_debug_hp_regen_total),
		float(xp_mult),
		int(enemy_count),
		float(drop_chance),
		float(cc),
		float(cd),
		int(total_dmg),
		float(_debug_dps),
		top_name.replace(",", ";"),
		int(top_dmg),
	])
	_debug_log_file.flush()

func get_weapon_count() -> int:
	# Counts distinct weapons currently owned (level > 0).
	var level_vars: Array[String] = [
		"runeAxe_level",
		"icespear_level",
		"tornado_level",
		"javelin_level",
		"metalSpike_level",
		"mosh_level",
		"pentagram_level",
		"iceSpikes_level",
		"beer_level",
		"treble_level",
		"bass_level",
		"amp_wave_level",
		"rebellion_level",
		"corpse_rain_level",
		"galdr_level",
		"bomb_banger_level",
		"bone_smash_level",
		"razor_level",
	]
	var count: int = 0
	for v in level_vars:
		var lvl: int = int(get(v))
		if lvl > 0:
			count += 1
	return count

# Health regeneration (per second)
var hp_regen_per_sec: float = 0.0
var _hp_regen_accum: float = 0.0
var _hp_regen_block_timer: float = 0.0
const HP_REGEN_BLOCK_AFTER_HIT_SEC: float = 1.5

const BONE_SMASH_SCENE: PackedScene = preload("res://Player/Attack/bone_smash.tscn")
const BOMB_BANGER_SCENE: PackedScene = preload("res://Player/Attack/bomb_banger.tscn")
const AXE_EXTRA_DELAY : float = 0.1   # gap after each swing, tweak as needed
const AXE_SPAWN_OFFSET : Vector2 = Vector2(0, -40)  # raise axe 40px above player
# Attacks
var iceSpear = preload("res://Player/Attack/ice_spear.tscn")
var tornado = preload("res://Player/Attack/tornado.tscn")
var javelin = preload("res://Player/Attack/javelin.tscn")
var metalSpike = preload("res://Player/Attack/metal_spike.tscn")
var mosh_projectile_scene = preload("res://Player/Attack/mosh_projectile.tscn")
var pentagram = preload("res://Player/Attack/pentagram.tscn")
var ice_spikes = preload("res://Player/Attack/ice_spikes.tscn")
@export var beer: PackedScene = preload("res://Player/Attack/beer.tscn")
@export var galdr_chant_scene: PackedScene = preload("res://Player/Attack/galdr_chant.tscn")
# Razor Picks projectile scene
@export var razor_pick_scene: PackedScene = preload("res://Player/Attack/razor_pick.tscn")
@export var runeAxe_scene: PackedScene = preload("res://Player/Attack/rune_axe.tscn")
@export var treble_scene: PackedScene = preload("res://Player/Attack/treble.tscn")
@export var bass_scene: PackedScene = preload("res://Player/Attack/bass.tscn")
@export var amp_wave_scene: PackedScene = preload("res://Player/Attack/amp_wave.tscn")
@export var corpse_rain_scene: PackedScene = preload("res://Player/Attack/corpse_rain.tscn")
@export var rebellion_scene: PackedScene = preload("res://Player/Attack/rebellion.tscn")
# NEW Attacks
@export var bomb_banger_scene: PackedScene = preload("res://Player/Attack/bomb_banger.tscn")
@export var bone_smash_scene: PackedScene  = preload("res://Player/Attack/bone_smash.tscn")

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
@onready var RazorTimer: Timer        = $RazorTimer
@onready var RazorAttackTimer: Timer  = $RazorAttackTimer
@onready var RuneAxeTimer       : Timer = $RuneAxeTimer
@onready var RuneAxeAttackTimer : Timer = $RuneAxeAttackTimer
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

# How many volleys we have queued
var razor_ammo: int = 0
# Upgrades
var collected_upgrades = []
var upgrade_options = []
var projectiles = []
var speed = 0

var runeAxe_level: int = 0
var runeAxe_slices: int = 0
var runeAxe_volley_delay: float = 0.7   # time between each slice in the volley

# IceSpear
var icespear_ammo = 0
var icespear_baseammo = 0
var icespear_attackspeed = 1.5
var icespear_level = 0

# Tornado
var tornado_ammo = 0
var tornado_baseammo = 0
var tornado_attackspeed = 3
var tornado_level = 0

# Javelin
var javelin_ammo = 0
var javelin_level = 0

# Metal Spike
var metalSpike_ammo = 0
var metalSpike_baseammo = 0
var metalSpike_attackspeed = 2.0
var metalSpike_level = 0
var metalSpike_instances = []
var metalSpike_orbiter = metalSpike.instantiate()
var orbit_radius: float = 50

# Mosh Projectile
var mosh_ammo = 0
var mosh_baseammo = 0
var mosh_attackspeed = 2.0
var mosh_level = 0

# Pentagram
var pentagram_ammo = 0
var pentagram_baseammo = 0
var pentagram_attackspeed = 1.0
var pentagram_level = 0
var pentagram_instance = null

# Ice Spikes
var iceSpikes_ammo = 0
var iceSpikes_baseammo = 0
var iceSpikes_attackspeed = 3.0
var iceSpikes_level = 0

# Beer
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

# Rebellion (Megaphone aura / charm)
var rebellion_level: int = 0
var rebellion_ammo: int = 0
var rebellion_baseammo: int = 1
var rebellion_attackspeed: float = 8.0

var corpse_rain_level: int = 0
var corpse_rain_ammo: int = 0
var corpse_rain_baseammo: int = 5  # Always 5 sprites per volley
var corpse_rain_attackspeed: float = 2.0
var corpse_rain_damage: int = 2

# Laurelei - Galdr Chant
var galdr_level: int = 0
var galdr_node: Node = null

# Bomb Banger
var bomb_banger_level: int = 0
var bomb_banger_ammo: int = 0
var bomb_banger_baseammo: int = 0
var bomb_banger_attackspeed: float = 5.0  # cooldown between volleys (includes time for explosion)

# Bone Smash
var bone_smash_level: int = 0
var bone_smash_ammo: int = 0
var bone_smash_baseammo: int = 0
var bone_smash_attackspeed: float = 4.0   # cooldown between drops
var bone_smash_damage: int = 8
var bone_smash_speed: float = 600.0

# Razor Picks
var razor_level: int = 0
var razor_picks_per_volley: int = 0
var razor_volley_delay: float = 0.0  # Delay between picks in a volley
# Enemy Related
var enemy_close = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var walkTimer: Timer = get_node("%walkTimer")

# GUI
@onready var expBar = get_node("%ExperienceBar")
@onready var lblLevel = get_node("%lbl_level")
@onready var levelPanel = get_node("%LevelUp")
@onready var upgradeOptions = get_node("%UpgradeOptions")
@onready var upgradeScroll: ScrollContainer = get_node_or_null("%UpgradeScroll") as ScrollContainer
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
@onready var btnMenu = get_node("%btn_menu")
var voice_player: AudioStreamPlayer
var result_pulse_tween: Tween = null
const METAL_FONT = preload("res://Font/metal lord.otf")
const START_SOUND = preload("res://Audio/SoundEffect/start.mp3")
const PauseMenuScene := preload("res://Player/GUI/pause_menu.tscn")
var pause_menu: Control = null
const DebugMenuScene := preload("res://Player/GUI/debug_menu.tscn")
var debug_menu: Control = null
var debug_god_mode: bool = false
var _is_quitting: bool = false
var _debug_seq := ["CTRL", "M", "S"]
var _debug_seq_index: int = 0
var _debug_seq_timer: float = 0.0
const DEBUG_SEQ_TIMEOUT := 2.5

var gui_node: Node = null

 

const RazorPickScene = preload("res://Player/Attack/razor_pick.tscn")
# Signal
@warning_ignore("unused_signal")
signal playerdeath

# Sprite frame safety helpers -------------------------------------------------
func _sheet_max_frame() -> int:
	# Returns the highest valid frame index for the current sprite sheet.
	if sprite == null:
		return 0
	var total: int = sprite.hframes * sprite.vframes
	return max(total - 1, 0)

func _sync_frame_cap() -> void:
	# Keep character_max_frames aligned to the sheet and clamp current frame safely.
	if sprite == null:
		return
	character_max_frames = clamp(character_max_frames, 0, _sheet_max_frame())
	sprite.frame = clamp(sprite.frame, 0, character_max_frames)

func _advance_walk_frame() -> void:
	# Advance animation using modulo so we never exceed sheet bounds.
	if sprite == null:
		return
	_sync_frame_cap()
	var span := character_max_frames + 1
	if span <= 0:
		return
	sprite.frame = (sprite.frame + 1) % span

func _ready() -> void:
	var shape := grab_collision.shape as CircleShape2D
	if shape:
		base_grab_radius = shape.radius
	_apply_meta_upgrades()
	_setup_debug_hud()
	_update_pickup_radius()
	if healthBar:
		healthBar.max_value = maxhp
		healthBar.value = hp
	voice_player = AudioStreamPlayer.new()
	add_child(voice_player)
	# Keep player input active even while paused (movement is guarded in _physics_process)
	process_mode = Node.PROCESS_MODE_ALWAYS
	gui_node = get_node_or_null("GUILayer/GUI")
	if gui_node and pause_menu == null:
		pause_menu = PauseMenuScene.instantiate()
		gui_node.add_child(pause_menu)
		if pause_menu.has_method("connect"):
			pass
		if pause_menu.has_signal("resume_requested"):
			pause_menu.resume_requested.connect(_on_pause_resume)
		if pause_menu.has_signal("quit_requested"):
			pause_menu.quit_requested.connect(_on_pause_quit)
	# Finish initializing the run (timers, starting weapon, spawner hooks, etc.)
	_post_ready_init()

func _post_ready_init() -> void:
	# Initialize all timers at the start to avoid conflicts
	if iceSpearTimer:
		# Pause ice spear cadence during level-up/pause screens to avoid firing while paused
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
		#print("🔊 [TREBLE DEBUG] TrebleTimer initialized with wait_time=", treble_attackspeed, ", stopped=", TrebleTimer.is_stopped(), ", valid=", is_instance_valid(TrebleTimer))
	else:
		push_error("TrebleTimer is null in _ready!")
	if TrebleAttackTimer:
		TrebleAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
		TrebleAttackTimer.wait_time = 0.1
		TrebleAttackTimer.stop()
		#print("🔊 [TREBLE DEBUG] TrebleAttackTimer initialized with wait_time=0.1, stopped=", TrebleAttackTimer.is_stopped(), ", valid=", is_instance_valid(TrebleAttackTimer))
	else:
		push_error("TrebleAttackTimer is null in _ready!")
	if BassTimer:
		BassTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
		BassTimer.wait_time = bass_attackspeed
		BassTimer.stop()
		#print("🔊 [BASS DEBUG] BassTimer initialized with wait_time=", bass_attackspeed, ", stopped=", BassTimer.is_stopped(), ", valid=", is_instance_valid(BassTimer))
	else:
		push_error("BassTimer is null in _ready!")
	if BassAttackTimer:
		BassAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
		BassAttackTimer.wait_time = 0.1
		BassAttackTimer.stop()
		#print("🔊 [BASS DEBUG] BassAttackTimer initialized with wait_time=0.1, stopped=", BassAttackTimer.is_stopped(), ", valid=", is_instance_valid(BassAttackTimer))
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
		# Pause corpse rain cadence when the game is paused (e.g., level-up screen)
		CorpseRainTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
		CorpseRainTimer.wait_time = corpse_rain_attackspeed
		CorpseRainTimer.stop()
		#print("💀 [CORPSE DEBUG] CorpseRainTimer initialized with wait_time=", corpse_rain_attackspeed, ", stopped=", CorpseRainTimer.is_stopped())
	else:
		push_error("CorpseRainTimer is null in _ready!")
	if CorpseRainAttackTimer:
		# Also pause the per-piece volley timer during pauses to avoid dumping all ammo at resume
		CorpseRainAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
		CorpseRainAttackTimer.wait_time = 0.1
		CorpseRainAttackTimer.stop()
		#print("💀 [CORPSE DEBUG] CorpseRainAttackTimer initialized with wait_time=0.1, stopped=", CorpseRainAttackTimer.is_stopped())
	else:
		push_error("CorpseRainAttackTimer is null in _ready!")
	# --- NEW: ensure BombBanger & BoneSmash timers exist + are wired ---
	BombBangerTimer = _ensure_timer(BombBangerTimer, "BombBangerTimer", bomb_banger_attackspeed, Callable(self, "_on_bomb_banger_timer_timeout"))
	BombBangerAttackTimer = _ensure_timer(BombBangerAttackTimer, "BombBangerAttackTimer", 0.08, Callable(self, "_on_bomb_banger_attack_timer_timeout"))
	BombBangerTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
	BombBangerAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
	BombBangerTimer.stop()
	BombBangerAttackTimer.stop()

	BoneSmashTimer = _ensure_timer(BoneSmashTimer, "BoneSmashTimer", bone_smash_attackspeed, Callable(self, "_on_bone_smash_timer_timeout"))
	BoneSmashAttackTimer = _ensure_timer(BoneSmashAttackTimer, "BoneSmashAttackTimer", 0.10, Callable(self, "_on_bone_smash_attack_timer_timeout"))
	BoneSmashTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
	BoneSmashAttackTimer.process_mode = Node.PROCESS_MODE_PAUSABLE
	BoneSmashTimer.stop()
	BoneSmashAttackTimer.stop()

	# Ensure LevelUp panel uses a fixed minimum width and does not stretch with anchors
	if levelPanel:
		var _cms = Vector2(620, 0)
		if levelPanel.has_method("get_custom_minimum_size"):
			_cms = levelPanel.get_custom_minimum_size()
		# set desired minimum width while preserving current min height
		levelPanel.custom_minimum_size = Vector2(620, _cms.y)
		# Collapse vertical/horizontal anchors so control uses offsets instead of stretching
		levelPanel.anchor_right = levelPanel.anchor_left
		levelPanel.anchor_bottom = levelPanel.anchor_top

	# Set up character based on Global.selected_character
	if Global.selected_character:
		sprite.texture = load(Global.selected_character)
		if Global.selected_character == "res://Textures/Player/axel_sprite.png":
			sprite.scale = Vector2(0.5, 0.5)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			upgrade_character("mosh1")
			#print("Starting weapon for Axel: mosh1")
		elif Global.selected_character == "res://Textures/Player/lucias_sprite.png":
			sprite.scale = Vector2(0.128, 0.128)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			upgrade_character("iceSpikes1")
			#print("Starting weapon for Lucias: iceSpikes1")
		elif Global.selected_character == "res://Textures/Player/brutus_sprite.png":
			sprite.scale = Vector2(0.16, 0.11)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			upgrade_character("beer1")
			#print("Starting weapon for Brutus: beer1")
		elif Global.selected_character == "res://Textures/Player/aiden_sprite.png":
			sprite.scale = Vector2(0.128, 0.128)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			upgrade_character("icespear1")
			#print("Starting weapon for Aiden: icespear1")
		elif Global.selected_character == "res://Textures/Player/doug_sprite.png":
			sprite.scale = Vector2(0.116, 0.11)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			upgrade_character("pentagram1")
			upgrade_character("bone_smash1")
			#print("Starting weapon for Doug: pentagram1")
		elif Global.selected_character == "res://Textures/Player/jesse_sprite.png":
			sprite.scale = Vector2(0.128, 0.134)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			sprite.position = Vector2(0, -5)
			upgrade_character("razorpick1")
			#print("Starting weapon for Jesse: razorpick1")
		elif Global.selected_character == "res://Textures/Player/malcolm_sprite.png":
			sprite.scale = Vector2(0.12, 0.12)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			upgrade_character("runeaxe1")
			#print("Starting weapon for Malcolm: runeaxe1, runeAxe_level=", runeAxe_level, ", RuneAxeTimer running=", !RuneAxeTimer.is_stopped())
		elif Global.selected_character == "res://Textures/Player/xavier_sprite.png":
			sprite.scale = Vector2(0.12, 0.12)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			upgrade_character("treble1")
			upgrade_character("bass1")
			#print("🔊 [TREBLE DEBUG] Starting weapon for Xavier: treble1, treble_level=", treble_level, ", TrebleTimer running=", !TrebleTimer.is_stopped())
			#print("🔊 [BASS DEBUG] Starting weapon for Xavier: bass1, bass_level=", bass_level, ", BassTimer running=", !BassTimer.is_stopped())
		elif Global.selected_character == "res://Textures/Player/stryker_sprite.png":
			sprite.scale = Vector2(0.12, 0.12)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			upgrade_character("ampwave1")
			#print("Starting weapon for Stryker: ampwave1")
		elif Global.selected_character == "res://Textures/Player/kyle_sprite.png":
			sprite.scale = Vector2(0.12, 0.12)
			sprite.hframes = 6
			sprite.vframes = 1
			character_max_frames = 5
			upgrade_character("corpse_rain1")
			upgrade_character("bomb_banger1")
			#print("Starting weapon for Kyle: corpse_rain1")
		elif Global.selected_character == "res://Textures/Player/artie_sprite.png":
			sprite.scale = Vector2(0.22, 0.22)
			sprite.hframes = 3
			sprite.vframes = 3
			character_max_frames = 7  # Uses frames 0-7 (last frame unused)
			upgrade_character("javelin1")
			upgrade_character("rebellion1")
		elif Global.selected_character == "res://Textures/Player/laurelei_sprite.png":
			sprite.scale = Vector2(0.18, 0.18)
			sprite.hframes = 3
			sprite.vframes = 3
			character_max_frames = 6  # Uses frames 0-6 (7 frames total)
			# Laurelei starts with Galdr Chant level 1
			upgrade_character("galdr1")
		#print("Player sprite set to:", Global.selected_character, "with scale:", sprite.scale, "position:", sprite.position, "hframes:", sprite.hframes, "vframes:", sprite.vframes)
	else:
		sprite.texture = load("res://Textures/Player/axel_sprite.png")
		sprite.scale = Vector2(0.5, 0.5)
		sprite.hframes = 6
		sprite.vframes = 1
		character_max_frames = 5
		upgrade_character("mosh1")
		#print("Player sprite defaulted to: res://Textures/Player/axel_sprite.png with scale:", sprite.scale, "hframes:", sprite.hframes, "vframes:", sprite.vframes, "Starting weapon: mosh1")
	# Clamp to the actual sprite sheet size in case character_max_frames overshoots
		_sync_frame_cap()
	
	# Apply character-specific traits (stats bonuses/penalties)
	_apply_character_traits()

	# Connect boss_defeated signals for existing enemies
	var enemies = get_tree().get_nodes_in_group("enemy")
	for enemy in enemies:
		if enemy.has_signal("boss_defeated") and not enemy.boss_defeated.is_connected(_on_boss_defeated):
			enemy.boss_defeated.connect(_on_boss_defeated)
			#print("Connected boss_defeated signal for enemy in _ready: ", enemy.scene_file_path)

	var spawner = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner and spawner.has_signal("changetime"):
		spawner.changetime.connect(_on_spawner_changetime)
	else:
		# Some scenes may not include the spawner; don't treat it as a fatal error.
		push_warning("Enemy spawner not found in 'enemy_spawner' group!")

	# Start attacks for active weapons
	attack()
	#print("attack() called, RuneAxeTimer running=", !RuneAxeTimer.is_stopped())
	
	# Show "ROCK ON!" intro then play character voice
	_show_level_intro()

	set_expbar(experience, calculate_experiencecap())
	_on_hurt_box_hurt(0, 0, 0)
	
	# Ensure gold counter UI is present under the GUI layer and refresh display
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
			
	# If a GoldCounterUI exists directly under the Player (duplicate from older code),
	# move it into the GUI CanvasLayer so there's only one visible instance.
	var local_dup = get_node_or_null("GoldCounterUI")
	if local_dup and local_dup.get_parent() == self:
		if gui_node:
			remove_child(local_dup)
			gui_node.add_child(local_dup)
			local_dup.name = "GoldCounterUI"
		else:
			# no GUI parent found - remove the duplicate to avoid confusion
			local_dup.queue_free()

	if deathPanel:
		deathPanel.z_index = 10
	else:
		push_error("DeathPanel not found!")

	# Add fallback timer to check boss signal connections
	var timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.connect("timeout", _check_boss_signal)
	add_child(timer)

func _exit_tree() -> void:
	# Scene is tearing down (e.g. Quit). Avoid starting timers / touching UI.
	_is_quitting = true
	_debug_close_log_file()

func _apply_meta_upgrades() -> void:
	if typeof(Global) == TYPE_NIL:
		return
	var level := Global.get_meta_level("meta_power")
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
	level = Global.get_meta_level("meta_projectile_speed")
	# +5% projectile speed per meta rank (max +25%)
	projectile_speed_multiplier += 0.05 * level
	level = Global.get_meta_level("meta_area")
	# +5% area per meta rank (max +10%)
	spell_size += 0.05 * level
	level = Global.get_meta_level("meta_regen")
	# +0.2 HP/sec per meta rank
	hp_regen_per_sec += 0.2 * level
	level = Global.get_meta_level("meta_luck")
	# +5% luck per meta rank (max +25%)
	luck_base = 0.25 + (0.05 * level)
	luck_run_bonus = 0.0
	level = Global.get_meta_level("meta_crit_damage")
	# +10% crit damage per meta rank (max +50%)
	crit_damage_multiplier = clampf(1.5 + (0.10 * level), CRIT_DAMAGE_MULT_MIN, CRIT_DAMAGE_MULT_CAP)
	level = Global.get_meta_level("meta_gold")
	# +10% gold per meta rank (max +50%)
	gold_multiplier *= 1.0 + (0.10 * level)

# Gold multiplier for character traits (Kyle)
var gold_multiplier: float = 1.0

func _apply_character_traits() -> void:
	# Apply unique stat bonuses/penalties based on selected character
	var char_path: String = Global.selected_character if Global else ""
	var char_name: String = char_path.get_file().replace("_sprite.png", "").replace(".png", "")
	
	match char_name:
		"axel":
			# Thrash Metal: Fast, aggressive, relentless
			# +15% Attack Speed, +10% Movement Speed, -15% HP
			spell_cooldown += 0.15  # Faster cooldowns
			movement_speed *= 1.10
			maxhp = int(maxhp * 0.85)
			hp = mini(hp, maxhp)
		
		"lucias":
			# Black Metal: Slow, hypnotic, atmospheric
			# +20% Spell Area, +15% Effect Duration, -10% Movement Speed
			spell_size += 0.20
			effect_duration_multiplier *= 1.15
			movement_speed *= 0.90
		
		"brutus":
			# Death Metal: Pure brutal devastation
			# +25% Damage, -10% Movement Speed, -10% Pickup Radius
			damage_multiplier *= 1.25
			movement_speed *= 0.90
			pickup_radius_bonus -= 10.0
		
		"aiden":
			# Power Metal: The questing hero
			# +20% XP Gain, +10% Movement Speed, -15% Damage
			xp_multiplier *= 1.20
			movement_speed *= 1.10
			damage_multiplier *= 0.85
		
		"doug":
			# Doom Metal: Everything... slows... down...
			# +20% Damage, +15% HP, -25% Attack Speed
			damage_multiplier *= 1.20
			maxhp = int(maxhp * 1.15)
			hp = maxhp
			spell_cooldown -= 0.25  # Slower cooldowns (negative = longer)
		
		"jesse":
			# Glam Metal: Style over substance
			# +30% Pickup Radius, +10% Movement Speed, -20% Armor (can go negative effect)
			pickup_radius_bonus += 30.0
			movement_speed *= 1.10
			armor = maxi(0, armor - 2)  # Lose 2 armor but can't go below 0
		
		"malcolm":
			# Folk Metal: Patient and enduring
			# +50% HP Regen, +10% Effect Duration, -10% Damage
			hp_regen_per_sec *= 1.50
			# Give a small base regen if none exists
			if hp_regen_per_sec == 0.0:
				hp_regen_per_sec = 0.5
			effect_duration_multiplier *= 1.10
			damage_multiplier *= 0.90
		
		"xavier":
			# Prog Metal: Complex arrangements
			# +25% Spell Area, +15% Effect Duration, -15% Attack Speed
			spell_size += 0.25
			effect_duration_multiplier *= 1.15
			spell_cooldown -= 0.15  # Slower cooldowns
		
		"stryker":
			# Industrial Metal: Armored, mechanical
			# +3 Armor, +10% Damage, -15% Movement Speed
			armor += 3
			damage_multiplier *= 1.10
			movement_speed *= 0.85
		
		"laurelei":
			# Viking Metal: Swift raider
			# +20% Movement Speed, +10% Damage, -20% HP Regen, -10% HP
			movement_speed *= 1.20
			damage_multiplier *= 1.10
			hp_regen_per_sec *= 0.80
			maxhp = int(maxhp * 0.90)
			hp = mini(hp, maxhp)
		
		"kyle":
			# Nu Metal: Street-smart hustler
			# +25% Gold, +15% Pickup Radius, -15% XP Gain
			gold_multiplier = 1.25  # Applied in gold collection
			pickup_radius_bonus += 15.0
			xp_multiplier *= 0.85
		
		"artie":
			# Punk: Fast, loud, DIY chaos
			# +20% Attack Speed, +10% Movement Speed, -20% Spell Area, -10% Damage
			spell_cooldown += 0.20  # Faster cooldowns
			movement_speed *= 1.10
			spell_size -= 0.20
			damage_multiplier *= 0.90
	
	#print("Applied character traits for: ", char_name)

# Level intro variables
var intro_layer: CanvasLayer = null
var intro_label: Label = null
var intro_sound: AudioStreamPlayer = null
var intro_pulse_tween: Tween = null
const DARK_RED = Color(0.7, 0.1, 0.1, 1.0)
const OUTLINE_DARK = Color(0.2, 0.0, 0.0, 1.0)

func _show_level_intro() -> void:
	# Pause the game and stop any stage music
	get_tree().paused = true
	_stop_stage_music()
	
	# Create canvas layer for intro overlay
	intro_layer = CanvasLayer.new()
	intro_layer.layer = 100
	intro_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(intro_layer)
	
	# Semi-transparent dark background
	var bg = ColorRect.new()
	bg.color = Color(0, 0, 0, 0.5)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_layer.add_child(bg)
	
	# "ROCK ON!" label
	intro_label = Label.new()
	intro_label.text = "ROCK ON!"
	intro_label.add_theme_font_override("font", METAL_FONT)
	intro_label.add_theme_font_size_override("font_size", 72)
	intro_label.add_theme_color_override("font_color", DARK_RED)
	intro_label.add_theme_color_override("font_outline_color", OUTLINE_DARK)
	intro_label.add_theme_constant_override("outline_size", 8)
	intro_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intro_label.set_anchors_preset(Control.PRESET_CENTER)
	intro_label.anchor_top = 0.25
	intro_label.anchor_bottom = 0.25
	intro_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	intro_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	intro_layer.add_child(intro_label)
	
	# Sound player
	intro_sound = AudioStreamPlayer.new()
	intro_sound.stream = START_SOUND
	intro_sound.volume_db = 0.0
	intro_sound.process_mode = Node.PROCESS_MODE_ALWAYS
	intro_sound.finished.connect(_on_intro_sound_finished)
	add_child(intro_sound)
	
	# Start pulse animation
	_start_intro_pulse()
	
	# Play the sound
	intro_sound.play()

func _start_intro_pulse() -> void:
	if intro_pulse_tween and intro_pulse_tween.is_valid():
		intro_pulse_tween.kill()
	
	intro_label.pivot_offset = intro_label.size / 2
	intro_pulse_tween = create_tween().set_loops()
	intro_pulse_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	intro_pulse_tween.tween_property(intro_label, "scale", Vector2(1.15, 1.15), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	intro_pulse_tween.tween_property(intro_label, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_intro_sound_finished() -> void:
	if intro_pulse_tween and intro_pulse_tween.is_valid():
		intro_pulse_tween.kill()
	
	# Fade out intro
	var fade_tween = create_tween()
	fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_tween.tween_property(intro_label, "modulate:a", 0.0, 0.3)
	fade_tween.tween_callback(_cleanup_intro)

func _cleanup_intro() -> void:
	if intro_layer:
		intro_layer.queue_free()
		intro_layer = null
	if intro_sound:
		intro_sound.queue_free()
		intro_sound = null
	intro_label = null
	intro_pulse_tween = null
	
	# Unpause and start stage music
	get_tree().paused = false
	_start_stage_music()
	
	# Play character voice intro
	_play_voice("intro")

func _stop_stage_music() -> void:
	# Stop all AudioStreamPlayers in the level root (stage music)
	var level_root = get_tree().current_scene
	if level_root:
		for child in level_root.get_children():
			if child is AudioStreamPlayer:
				child.stop()

func _start_stage_music() -> void:
	# Start the first AudioStreamPlayer in the level root
	var level_root = get_tree().current_scene
	if level_root:
		for child in level_root.get_children():
			if child is AudioStreamPlayer:
				child.play()
				break  # Only start the first one, it chains to others

func _play_voice(cue: String) -> void:
	if typeof(Global) == TYPE_NIL:
		return
	var char_path: String = Global.selected_character
	if char_path == "":
		return
	var stream_path := Global.get_character_audio(char_path, cue)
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
	if event is InputEventKey and event.pressed and not event.echo:
		var step := _map_debug_key(event)
		if step != "":
			_advance_debug_sequence(step)
	if event is InputEventKey and event.pressed and event.keycode == KEY_T:
		#print("Cheat activated: Spawning boss immediately…")
		var spawner = get_tree().get_first_node_in_group("enemy_spawner")
		if spawner and not spawner.boss_spawned:
			# 1) Stop the real timer so it won’t overwrite us
			spawner.timer.stop()
			# 2) Set just before the trigger so next tick == 1180
			spawner.time = 1179
			# 3) Manually fire the timeout once → exactly one boss
			spawner._on_timer_timeout()
			# 4) Update your UI
			change_time(spawner.time)

		# Beer damage boost
		if beer_level > 0:
			beer_baseammo += 1
			for node in get_tree().get_nodes_in_group("beer"):
				if node.has_method("increase_damage"):
					node.increase_damage(100)
			var beer_scene = beer.instantiate()
			if beer_scene.has_method("increase_damage"):
				beer_scene.increase_damage(100)
			#print("Beer damage increased by 100")
		else:
			#print("Beer weapon not active, activating beer1")
			upgrade_character("beer1")
	# Pause/back handled via polling in _physics_process so it works even when UI consumes input.

	if event is InputEventKey and event.pressed and not event.echo:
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


func _activate_skip_cheat() -> void:
	# Jump clock near boss and fully max the starting kit for quick testing.
	var target_time := 1170  # 19:30
	var spawner = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner:
		spawner.time = target_time
		spawner.emit_signal("changetime", spawner.time)
		change_time(spawner.time)
	else:
		time = target_time
		change_time(time)
	_max_starting_weapon()


func _max_starting_weapon() -> void:
	var upgrades: Array[String] = []
	match Global.selected_character:
		"res://Textures/Player/axel_sprite.png":
			upgrades = ["mosh1", "mosh2", "mosh3", "mosh4"]
		"res://Textures/Player/lucias_sprite.png":
			upgrades = ["iceSpikes1", "iceSpikes2", "iceSpikes3", "iceSpikes4"]
		"res://Textures/Player/brutus_sprite.png":
			upgrades = ["beer1", "beer2", "beer3", "beer4"]
		"res://Textures/Player/aiden_sprite.png":
			upgrades = ["icespear1", "icespear2", "icespear3", "icespear4"]
		"res://Textures/Player/doug_sprite.png":
			upgrades = ["pentagram1", "pentagram2", "pentagram3", "pentagram4", "bone_smash1", "bone_smash2", "bone_smash3", "bone_smash4"]
		"res://Textures/Player/jesse_sprite.png":
			upgrades = ["razorpick1", "razorpick2", "razorpick3", "razorpick4"]
		"res://Textures/Player/malcolm_sprite.png":
			upgrades = ["runeaxe1", "runeaxe2", "runeaxe3", "runeaxe4"]
		"res://Textures/Player/xavier_sprite.png":
			upgrades = ["treble1", "treble2", "treble3", "treble4", "bass1", "bass2", "bass3", "bass4"]
		"res://Textures/Player/stryker_sprite.png":
			upgrades = ["ampwave1", "ampwave2", "ampwave3", "ampwave4"]
		"res://Textures/Player/kyle_sprite.png":
			upgrades = ["corpse_rain1", "corpse_rain2", "corpse_rain3", "corpse_rain4", "bomb_banger1", "bomb_banger2", "bomb_banger3", "bomb_banger4"]
		"res://Textures/Player/artie_sprite.png":
			upgrades = ["javelin1", "javelin2", "javelin3", "javelin4", "rebellion1", "rebellion2", "rebellion3", "rebellion4"]
		"res://Textures/Player/laurelei_sprite.png":
			upgrades = ["galdr1", "galdr2", "galdr3", "galdr4"]
		_:  # default
			upgrades = ["mosh1", "mosh2", "mosh3", "mosh4"]

	for u in upgrades:
		upgrade_character(u)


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
				#print("Fallback: Connected boss_defeated signal for: ", enemy.scene_file_path)


func _physics_process(delta):
	if _is_quitting:
		return
	# Pause/back: ESC on keyboard, B on controller (ui_cancel)
	# Use polling so it still works while focus is on UI.
	if Input.is_action_just_pressed("ui_cancel"):
		_toggle_pause_menu()
		return

	_update_debug_seq_timer(delta)
	_update_debug_hud(delta)
	if get_tree().paused:
		return
	movement()
	_update_fear_shiver(delta)
	if camera2d:
		camera2d.global_position = global_position
	if _hp_regen_block_timer > 0.0:
		_hp_regen_block_timer = maxf(_hp_regen_block_timer - delta, 0.0)
		_hp_regen_accum = 0.0
	elif hp_regen_per_sec > 0.0 and hp < maxhp:
		# hp is stored as an int, so regen needs to accumulate fractional values.
		_hp_regen_accum += hp_regen_per_sec * delta
		if _hp_regen_accum >= 1.0:
			var gain: int = int(floor(_hp_regen_accum))
			_hp_regen_accum -= float(gain)
			var before_hp: int = hp
			hp = min(hp + gain, maxhp)
			var actual_gain: int = maxi(hp - before_hp, 0)
			_debug_hp_regen_total += actual_gain
			_debug_hp_heal_total += actual_gain
			if healthBar:
				healthBar.value = hp
	else:
		# If regen isn't actively ticking, clear any leftover fractional amount.
		_hp_regen_accum = 0.0



func movement() -> void:
	if _fear_active:
		velocity = Vector2.ZERO
		if walkTimer:
			walkTimer.stop()
		move_and_slide()
		return
	var x_mov = Input.get_action_strength("right") - Input.get_action_strength("left")
	var y_mov = Input.get_action_strength("down") - Input.get_action_strength("up")
	var mov = Vector2(x_mov, y_mov)
	
	# Prog boss confusion: reverse all controls
	if _confusion_active:
		mov = -mov
	
	if mov.x > 0:
		sprite.flip_h = false
	elif mov.x < 0:
		sprite.flip_h = true

	if mov != Vector2.ZERO:
		last_movement = mov
	else:
		if last_movement == Vector2.ZERO:  # Set default facing if no movement
			last_movement = Vector2.UP    # Default to facing up when idle

	if mov != Vector2.ZERO:
		if walkTimer.is_stopped():
			_advance_walk_frame()
			#print("Sprite frame set to: ", sprite.frame, " max_frames: ", character_max_frames)
			walkTimer.start()

	velocity = mov.normalized() * movement_speed
	move_and_slide()


func attack():
	if _is_quitting or not is_inside_tree():
		return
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
	# --- Bomb Banger ---
	if bomb_banger_level > 0 and BombBangerTimer and not _is_weapon_disabled("bomb_banger"):
		BombBangerTimer.wait_time = bomb_banger_attackspeed * (1 - spell_cooldown)
		if BombBangerTimer.is_stopped():
			BombBangerTimer.start()
	elif BombBangerTimer and BombBangerAttackTimer:
		BombBangerTimer.stop()
		BombBangerAttackTimer.stop()
	# --- Bone Smash ---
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
		# ensure the volley‐starter is running
		if RazorTimer.is_stopped():
			RazorTimer.start()
	elif RazorTimer and RazorAttackTimer:
		# weapon locked or dropped—stop everything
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
			#print("🔊 [TREBLE DEBUG] attack() starting TrebleTimer, treble_level=", treble_level, ", wait_time=", TrebleTimer.wait_time, ", running=", !TrebleTimer.is_stopped())
	elif TrebleTimer and TrebleAttackTimer:
		TrebleTimer.stop()
		TrebleAttackTimer.stop()
		#print("🔊 [TREBLE DEBUG] attack() stopping TrebleTimer and TrebleAttackTimer, treble_level=", treble_level)
	if bass_level > 0 and BassTimer and not _is_weapon_disabled("bass"):
		BassTimer.wait_time = bass_attackspeed * (1 - spell_cooldown)
		if BassTimer.is_stopped():
			BassTimer.start()
			#print("🔊 [BASS DEBUG] attack() starting BassTimer, bass_level=", bass_level, ", wait_time=", BassTimer.wait_time, ", running=", !BassTimer.is_stopped())
	elif BassTimer and BassAttackTimer:
		BassTimer.stop()
		BassAttackTimer.stop()
		#print("🔊 [BASS DEBUG] attack() stopping BassTimer and BassAttackTimer, bass_level=", bass_level)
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
			#print("💀 [CORPSE DEBUG] attack() starting CorpseRainTimer, corpse_rain_level=", corpse_rain_level, ", wait_time=", CorpseRainTimer.wait_time)
	elif CorpseRainTimer and CorpseRainAttackTimer:
		CorpseRainTimer.stop()
		CorpseRainAttackTimer.stop()
		#print("💀 [CORPSE DEBUG] attack() stopping CorpseRainTimer and CorpseRainAttackTimer, corpse_rain_level=", corpse_rain_level)

func _on_hurt_box_hurt(damage, _angle, _knockback):
	if debug_god_mode:
		return
	_hp_regen_block_timer = HP_REGEN_BLOCK_AFTER_HIT_SEC
	var actual: int = int(clamp(damage - armor, 1.0, 999.0))
	_debug_hp_damage_taken_total += actual
	hp -= actual
	healthBar.max_value = maxhp
	healthBar.value = hp
	_flash_player_tint(Color(1, 0.25, 0.25, 1.0), 0.18)
	if hp <= 0:
		death()

func _toggle_pause_menu() -> void:
	if pause_menu == null:
		return
	if get_tree().paused and pause_menu.visible:
		_on_pause_resume()
	else:
		get_tree().paused = true
		pause_menu.call("open")

func _on_pause_resume() -> void:
	if pause_menu:
		pause_menu.call("close")
	get_tree().paused = false

func _on_pause_quit() -> void:
	_is_quitting = true
	if pause_menu:
		pause_menu.call("close")
	get_tree().paused = false
	process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().change_scene_to_file("res://TitleScreen/menu.tscn")

func _map_debug_key(event: InputEventKey) -> String:
	if event.keycode == KEY_CTRL:
		return "CTRL"
	if event.keycode == KEY_M:
		return "M"
	if event.keycode == KEY_S:
		return "S"
	return ""

func _advance_debug_sequence(step: String) -> void:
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

func _update_debug_seq_timer(delta: float) -> void:
	if _debug_seq_timer > 0.0:
		_debug_seq_timer -= delta
		if _debug_seq_timer <= 0.0:
			_debug_seq_index = 0
			_debug_seq_timer = 0.0

func _show_debug_menu() -> void:
	if gui_node == null:
		return
	if debug_menu == null:
		debug_menu = DebugMenuScene.instantiate()
		gui_node.add_child(debug_menu)
		debug_menu.call("set_player", self)
	elif debug_menu.has_method("set_player"):
		debug_menu.call("set_player", self)
	get_tree().paused = true
	debug_menu.call("open")
		
func heal(amount: int) -> void:
	# Centralized healing so pickups can call player.heal()
	var before_hp: int = hp
	hp = min(hp + amount, maxhp)
	var actual: int = maxi(hp - before_hp, 0)
	_debug_hp_heal_total += actual
	if healthBar:
		healthBar.value = hp
	_flash_player_tint(Color(0.5, 1.0, 0.5, 1.0), 0.2)

func _flash_player_tint(color: Color, duration: float) -> void:
	if not sprite:
		return
	var t := create_tween()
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

func apply_fear(duration: float = 2.0) -> void:
	# Extends fear if called repeatedly.
	_fear_token += 1
	var token := _fear_token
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
	await get_tree().create_timer(max(duration, 0.05)).timeout
	if token != _fear_token:
		return
	_fear_active = false
	if sprite:
		sprite.modulate = _get_status_tint()
		sprite.position = _fear_base_sprite_pos

func apply_poison(duration: float = 4.0, tick_damage: int = 1, tick_interval: float = 0.5) -> void:
	# Extends poison if called repeatedly.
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
		if debug_god_mode:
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

func _update_fear_shiver(delta: float) -> void:
	if not sprite:
		return
	if not _fear_active:
		return
	_fear_shiver_t += delta
	# Small left/right jitter to emulate a shiver.
	var amp := 3.0
	var shake := sin(_fear_shiver_t * 55.0) * amp + sin(_fear_shiver_t * 89.0) * (amp * 0.6)
	sprite.position = _fear_base_sprite_pos + Vector2(shake, 0.0)

func apply_confusion(duration: float = 5.0) -> void:
	# Reverses player controls for the duration
	_confusion_token += 1
	var token := _confusion_token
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

func disable_random_weapon(duration: float = 5.0) -> void:
	# Disables a random ACQUIRED weapon for the duration
	# Use collected_upgrades to find weapons the player actually has
	var acquired_weapon_bases: Dictionary = {}
	for upgrade in collected_upgrades:
		if not UpgradeDb.UPGRADES.has(upgrade):
			continue
		var data: Dictionary = UpgradeDb.UPGRADES[upgrade]
		if data.get("type", "") == "weapon":
			var base := _base_name(upgrade)
			acquired_weapon_bases[base] = true
	
	var active_weapons: Array[String] = []
	for base in acquired_weapon_bases.keys():
		active_weapons.append(base)
	
	if active_weapons.size() == 0:
		#print("[INDUS] No active weapons to disable")
		return
	
	_weapon_disable_token += 1
	var token := _weapon_disable_token
	_disabled_weapon_key = active_weapons[randi() % active_weapons.size()]
	_weapon_disabled = true
	
	#print("[INDUS] Disabling weapon: ", _disabled_weapon_key, " for ", duration, "s")
	
	# Stop the weapon timer immediately
	_stop_weapon_timer(_disabled_weapon_key)
	
	# Show disabled visual on weapon icon
	_update_weapon_disabled_visual(true)
	
	if get_tree() == null:
		return
	await get_tree().create_timer(max(duration, 0.05)).timeout
	if token != _weapon_disable_token:
		return
	_weapon_disabled = false
	#print("[INDUS] Re-enabling weapon: ", _disabled_weapon_key)
	
	# Restart the weapon timer
	_restart_weapon_timer(_disabled_weapon_key)
	
	_update_weapon_disabled_visual(false)
	_disabled_weapon_key = ""

func _update_weapon_disabled_visual(disabled: bool) -> void:
	if collectedWeapons == null:
		#print("[INDUS] collectedWeapons is null!")
		return
	#print("[INDUS] Searching for weapon icon: ", _disabled_weapon_key, " disabled=", disabled, " children=", collectedWeapons.get_child_count())
	for child in collectedWeapons.get_children():
		if child.has_method("set_disabled"):
			var upgrade_val = child.get("upgrade")
			#print("[INDUS]   Child upgrade: ", upgrade_val, " base: ", _base_name(str(upgrade_val)) if upgrade_val else "null")
			if upgrade_val and _base_name(str(upgrade_val)) == _disabled_weapon_key:
				#print("[INDUS]   MATCH FOUND! Setting disabled=", disabled)
				child.set_disabled(disabled)
				return
	#print("[INDUS] No matching weapon icon found")

func _stop_weapon_timer(weapon_key: String) -> void:
	# Stop the weapon's timer AND hide/destroy any existing weapon instances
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
			# Hide the pentagram instance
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
			# Hide javelin base if it exists
			var javelin_base = get_node_or_null("Attack/JavelinBase")
			if javelin_base:
				javelin_base.visible = false
		"metalSpike":
			# Hide all metal spike instances
			for spike in metalSpike_instances:
				if spike and is_instance_valid(spike):
					spike.visible = false
					spike.set_process(false)
					spike.set_physics_process(false)
		"galdr":
			# Galdr is an aura, destroy the node if it exists
			if galdr_node and is_instance_valid(galdr_node):
				galdr_node.queue_free()
				galdr_node = null
	#print("[INDUS] Stopped timer for: ", weapon_key)

func _restart_weapon_timer(weapon_key: String) -> void:
	# Restart the weapon's timer AND show any hidden weapon instances
	match weapon_key:
		"icespear":
			if icespear_level > 0 and iceSpearTimer: iceSpearTimer.start()
		"tornado":
			if tornado_level > 0 and tornadoTimer: tornadoTimer.start()
		"mosh":
			if mosh_level > 0 and moshTimer: moshTimer.start()
		"pentagram":
			if pentagram_level > 0 and pentagramTimer: pentagramTimer.start()
			# Show the pentagram instance again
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
			# Show javelin base again
			var javelin_base = get_node_or_null("Attack/JavelinBase")
			if javelin_base:
				javelin_base.visible = true
		"metalSpike":
			# Show all metal spike instances again
			for spike in metalSpike_instances:
				if spike and is_instance_valid(spike):
					spike.visible = true
					spike.set_process(true)
					spike.set_physics_process(true)
		"galdr":
			# Recreate the galdr aura node if the player has galdr
			if galdr_level > 0 and galdr_node == null and galdr_chant_scene:
				galdr_node = galdr_chant_scene.instantiate()
				if galdr_node:
					if galdr_node.has_method("set_level"):
						galdr_node.call("set_level", galdr_level)
					else:
						galdr_node.level = galdr_level
					add_child(galdr_node)
	#print("[INDUS] Restarted timer for: ", weapon_key)

func _is_weapon_disabled(weapon_key: String) -> bool:
	return _weapon_disabled and _disabled_weapon_key == weapon_key

func _update_pickup_radius() -> void:
	var shape := grab_collision.shape as CircleShape2D
	if not shape:
		return
	shape.radius = base_grab_radius + pickup_radius_bonus


func _on_ice_spear_timer_timeout():
	# Spear count is controlled here (ring/amount). The projectile itself is always one spear.
	var base_count: int = 1
	if icespear_level >= 3:
		base_count = 2
	icespear_ammo = mini(base_count + additional_attacks, MAX_ICESPEAR_AMMO)
	if icespear_ammo > 0:
		iceSpearAttackTimer.start()


func _on_ice_spear_attack_timer_timeout():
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
	# instead of refilling tornado_ammo, just fire
	spawn_tornado()
	# restart the cooldown timer
	tornadoAttackTimer.start()

func _on_tornado_attack_timer_timeout():
	# no longer needed—stop using this
	# just disable it so it doesn't fire again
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
	# Don't accumulate ammo across cycles; refill this cast only.
	iceSpikes_ammo = mini(iceSpikes_baseammo + additional_attacks, MAX_ICESPIKES_AMMO)
	if iceSpikes_ammo > 0:
		iceSpikesAttackTimer.start()


func _on_ice_spikes_attack_timer_timeout():
	if iceSpikes_ammo > 0:
		# Hard cap: prevent the whole screen filling with zones.
		var active := get_tree().get_nodes_in_group("ice_spike_zone").size()
		if active >= MAX_ACTIVE_ICE_SPIKE_ZONES:
			iceSpikes_ammo = 0
			iceSpikesAttackTimer.stop()
			return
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

	var viewport := get_viewport()
	var view_size: Vector2 = viewport.get_visible_rect().size if viewport else get_viewport_rect().size
	var cam: Camera2D = camera2d if camera2d else (viewport.get_camera_2d() if viewport else null)
	if cam:
		var zoomed := view_size * cam.zoom
		var half := zoomed * 0.5
		var center := cam.global_position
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

func _spawn_rune_axe_slice(dir: int) -> void:
	# 1) Instantiate the rune‐axe slice
	var slice = runeAxe_scene.instantiate() as Area2D

	# 2) Parent it under the Player so its position is local to you
	add_child(slice)

	# 3) Place it directly above the head
	slice.position = AXE_SPAWN_OFFSET

	# 4) Configure damage
	slice.damage = 2 + runeAxe_level

	# 5) Kick off the orbiting swing in the requested direction
	slice.start_swing(dir)

func spawn_javelin():
	var desired_count = mini(javelin_ammo + additional_attacks, MAX_JAVELIN_AMMO)
	var current_count = javelinBase.get_child_count()
	
	# Add new javelins if we need more
	while current_count < desired_count:
		var javelin_spawn = javelin.instantiate()
		javelin_spawn.global_position = global_position
		javelinBase.add_child(javelin_spawn)
		current_count += 1
	
	# Remove excess javelins if ring passive was removed
	while current_count > desired_count:
		var child = javelinBase.get_child(current_count - 1)
		if is_instance_valid(child):
			child.queue_free()
		current_count -= 1
	
	# Update all active javelins
	var get_javelins = javelinBase.get_children()
	for i in get_javelins:
		if i.has_method("update_javelin"):
			i.update_javelin()

func spawn_metalSpike():
	# 1) Clear out any existing orbiters
	for spike in metalSpike_instances:
		if is_instance_valid(spike):
			spike.queue_free()
	metalSpike_instances.clear()

	# 2) Determine the base count by weapon level:
	#    level 1 → 1 spike,  level 2 & 3 → 2 spikes,  level 4 → 3 spikes
	var base_count: int = 1
	if metalSpike_level >= 2:
		base_count = 2
	if metalSpike_level >= 4:
		base_count = 3

	# 3) Add ring bonus (capped)
	var total_spikes: int = mini(base_count + additional_attacks, MAX_METALSPIKE_AMMO)

	# 4) If we still have only one, just spawn that one
	if total_spikes <= 1:
		total_spikes = 1

	# 5) Compute equal spacing
	var angle_step: float = TAU / float(total_spikes)

	# 6) Instantiate all spikes
	for i in range(total_spikes):
		var spike = metalSpike.instantiate() as Node2D
		spike.level = metalSpike_level
		spike.angle = angle_step * i
		spike.orbit_radius = orbit_radius
		add_child(spike)
		metalSpike_instances.append(spike)

func spawn_tornado():
	# ——— 1) Cap total active tornado skulls ———
	var active = get_tree().get_nodes_in_group("enemy_tornado").size()
	if active >= 8:
		return

	# ——— 2) Determine how many to spawn based on level & ring bonus ———
	var base_count: int = 1
	if tornado_level >= 2:
		base_count = 3
	var total: int = mini(base_count + additional_attacks, MAX_TORNADO_AMMO)
	if total <= 0:
		return

	# ——— 3) Spawn each skull with our new parameters ———
	var base_angle = last_movement.angle()
	for i in range(total):
		var tw = tornado.instantiate() as Area2D

		# position & stats
		tw.global_position = global_position
		tw.level           = tornado_level
		tw.last_movement   = last_movement

		# new lifetime & homing limits
		tw.max_time_alive = 5.0
		tw.homing_radius  = 300.0

		# tag it so we can count/cull it globally
		tw.add_to_group("enemy_tornado")

		# — your original direction logic ——
		var dir_vec: Vector2
		if tornado_level == 4:
			# spiral 360°
			var theta = TAU * float(i) / float(total)
			dir_vec = Vector2(cos(theta), sin(theta))
		else:
			# ±10° spread cone
			var t: float = float(i) / float(total - 1) if total > 1 else 0.5
			var jitter = -10.0 + 20.0 * t
			var theta = base_angle + deg_to_rad(jitter)
			dir_vec = Vector2(cos(theta), sin(theta))
		tw.angle = dir_vec

		add_child(tw)


func _on_MoshTimer_timeout():
	if moshTimer and moshAttackTimer:
		#print("🌀 [DEBUG] MoshTimer timeout, refilling ammo to ", mosh_baseammo + additional_attacks)
		mosh_ammo = mini(mosh_baseammo + additional_attacks, MAX_MOSH_AMMO)
		if mosh_ammo > 0 and moshAttackTimer.is_stopped():
			moshAttackTimer.start()
	else:
		push_error("MoshTimer or MoshAttackTimer is null in _on_MoshTimer_timeout")


func _on_MoshAttackTimer_timeout():
	if moshAttackTimer:
		#print("🌀 [DEBUG] MoshAttackTimer timeout, ammo=", mosh_ammo)
		if mosh_ammo > 0:
			spawn_mosh()
			mosh_ammo -= 1
			if mosh_ammo > 0:
				moshAttackTimer.start()
			else:
				moshAttackTimer.stop()
	else:
		push_error("MoshAttackTimer is null in _on_MoshAttackTimer_timeout")

func spawn_mosh() -> void:
	# base direction
	var base_dir = last_movement.normalized()

	if mosh_level == 4:
		# Level 4: four‐ball swirling barrage
		for i in range(4):
			var proj = mosh_projectile_scene.instantiate()
			proj.global_position = global_position
			# spread 90° apart
			proj.direction        = base_dir.rotated(i * PI * 0.5)
			proj.camera2d         = camera2d
			proj.level            = mosh_level
			get_parent().add_child(proj)
	else:
		# Levels 1–3: single ball
		var proj = mosh_projectile_scene.instantiate()
		proj.global_position = global_position
		proj.direction        = base_dir
		proj.camera2d         = camera2d
		proj.level            = mosh_level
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


func calculate_experience(gem_exp: int) -> void:
	# Apply XP multiplier, then apply an early-game XP dampener so the first few minutes
	# don't over-level you (especially with XP meta + XP upgrades).
	# 0s: 15% XP → 720s: 100% XP
	var early_xp_t: float = clamp(float(time) / EARLY_XP_MULT_RAMP_SEC, 0.0, 1.0)
	var early_xp_mult: float = lerpf(EARLY_XP_MULT_START, 1.0, early_xp_t)
	var boosted_exp: int = int(ceil(float(gem_exp) * xp_multiplier * early_xp_mult))

	var exp_required := calculate_experiencecap()
	collected_experience += boosted_exp

	if experience + collected_experience >= exp_required:
		collected_experience -= exp_required - experience
		experience_level += 1
		experience = 0
		exp_required = calculate_experiencecap()
		levelup()
	else:
		experience += collected_experience
		collected_experience = 0

	set_expbar(experience, exp_required)

func calculate_experiencecap() -> int:
	var exp_cap: int = experience_level
	if experience_level < 20:
		exp_cap = experience_level * 5
	elif experience_level < 40:
		exp_cap = 95 + (experience_level - 19) * 8
	else:
		exp_cap = 255 + (experience_level - 39) * 12
	return exp_cap

func set_expbar(set_value = 1, set_max_value = 100):
	expBar.value = set_value
	expBar.max_value = set_max_value


func levelup():
	if sndLevelUpOverride:
		sndLevelUp.stream = sndLevelUpOverride
	sndLevelUp.play()
	lblLevel.text = str("Level: ", experience_level)
	# Center the levelPanel and animate it into view without stretching
	if levelPanel:
		# center anchors
		levelPanel.anchor_left = 0.5
		levelPanel.anchor_right = 0.5
		# set a fixed width based on custom_minimum_size (fallback to 360)
		var panel_w = levelPanel.custom_minimum_size.x if levelPanel.custom_minimum_size.x > 0 else 360
		# set offsets so the panel is centered around the anchor
		levelPanel.offset_left = -int(panel_w / 2)
		levelPanel.offset_right = int(panel_w / 2)
		levelPanel.offset_top = -180
		# animate to visible position (centered, top = 40)
		var _tween = levelPanel.create_tween()
		_tween.tween_property(levelPanel, "offset_top", 40.0, 0.25).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
		_tween.play()
	else:
		var _tween = null
	levelPanel.visible = true
	if upgradeScroll:
		# Reset scroll so the list starts at the top each level-up.
		upgradeScroll.set("scroll_vertical", 0)
	var options = 0
	var optionsmax = 3
	var luck_chance: float = get_effective_luck()
	if randf() < luck_chance:
		optionsmax = 4
	while options < optionsmax:
		var choice_item = get_random_item()
		var option_choice = itemOptions.instantiate()
		upgradeOptions.add_child(option_choice)
		# ensure the option populates correctly after it's in the scene tree
		if option_choice and choice_item != null:
			if option_choice.has_method("set_item_value"):
				option_choice.set_item_value(choice_item)
			else:
				# fallback: set the property and call populate if available
				option_choice.item = choice_item
				if option_choice.has_method("_populate"):
					option_choice._populate()
		# Make controller/keyboard navigation work: focus the first option
		if options == 0 and option_choice is Control:
			(option_choice as Control).call_deferred("grab_focus")
		options += 1
	get_tree().paused = true


func upgrade_character(upgrade):
	if _is_quitting or not is_inside_tree():
		return
	var _old_mosh_level = mosh_level
	var _old_pentagram_level = pentagram_level
	var _old_iceSpikes_level = iceSpikes_level
	var _old_beer_level = beer_level
	var _old_treble_level = treble_level
	var _old_bass_level = bass_level
	var _old_amp_wave_level = amp_wave_level
	var _old_corpse_rain_level = corpse_rain_level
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
			icespear_baseammo += 1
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
			bomb_banger_attackspeed = 5.0
			if BombBangerTimer: BombBangerTimer.start()
		"bomb_banger2":
			bomb_banger_level = 2
			bomb_banger_attackspeed = 4.5
			if BombBangerTimer: BombBangerTimer.start()
		"bomb_banger3":
			bomb_banger_level = 3
			bomb_banger_attackspeed = 4.0
			if BombBangerTimer: BombBangerTimer.start()
		"bomb_banger4":
			bomb_banger_level = 4
			bomb_banger_attackspeed = 3.5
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
				#print("🌀 Razor Picks upgraded to level 1, RazorTimer started, picks: ", razor_picks_per_volley, " volley delay: ", razor_volley_delay)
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
				#print("🌀 Razor Picks upgraded to level 2, RazorTimer started, picks: ", razor_picks_per_volley, " volley delay: ", razor_volley_delay)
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
				#print("🌀 Razor Picks upgraded to level 3, RazorTimer started, picks: ", razor_picks_per_volley, " volley delay: ", razor_volley_delay)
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
				#print("🌀 Razor Picks upgraded to level 4, RazorTimer started, picks: ", razor_picks_per_volley, " volley delay: ", razor_volley_delay)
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
				#print("🔊 [TREBLE DEBUG] Upgraded to treble1, treble_level=", treble_level, ", baseammo=", treble_baseammo, ", TrebleTimer started, running=", !TrebleTimer.is_stopped())
			else:
				push_error("TrebleTimer or TrebleAttackTimer is null for treble1")
		"treble2":
			treble_level = 2
			treble_baseammo += 1
			treble_damage += 1
			if TrebleTimer and TrebleAttackTimer:
				TrebleTimer.start()
				#print("🔊 [TREBLE DEBUG] Upgraded to treble2, treble_level=", treble_level, ", baseammo=", treble_baseammo, ", damage=", treble_damage, ", TrebleTimer started, running=", !TrebleTimer.is_stopped())
			else:
				push_error("TrebleTimer or TrebleAttackTimer is null for treble2")
		"treble3":
			treble_level = 3
			treble_baseammo += 1
			treble_speed += 50
			if TrebleTimer and TrebleAttackTimer:
				TrebleTimer.start()
				#print("🔊 [TREBLE DEBUG] Upgraded to treble3, treble_level=", treble_level, ", baseammo=", treble_baseammo, ", speed=", treble_speed, ", TrebleTimer started, running=", !TrebleTimer.is_stopped())
			else:
				push_error("TrebleTimer or TrebleAttackTimer is null for treble3")
		"treble4":
			treble_level = 4
			treble_baseammo += 2
			treble_damage += 2
			treble_speed += 100
			if TrebleTimer and TrebleAttackTimer:
				TrebleTimer.start()
				#print("🔊 [TREBLE DEBUG] Upgraded to treble4, treble_level=", treble_level, ", baseammo=", treble_baseammo, ", damage=", treble_damage, ", speed=", treble_speed, ", TrebleTimer started, running=", !TrebleTimer.is_stopped())
			else:
				push_error("TrebleTimer or TrebleAttackTimer is null for treble4")
		"bass1":
			bass_level = 1
			bass_baseammo = 3
			if BassTimer and BassAttackTimer:
				BassTimer.start()
				#print("🔊 [BASS DEBUG] Upgraded to bass1, bass_level=", bass_level, ", baseammo=", bass_baseammo, ", BassTimer started, running=", !BassTimer.is_stopped())
			else:
				push_error("BassTimer or BassAttackTimer is null for bass1")
		"bass2":
			bass_level = 2
			bass_baseammo += 1
			bass_damage += 1
			if BassTimer and BassAttackTimer:
				BassTimer.start()
				#print("🔊 [BASS DEBUG] Upgraded to bass2, bass_level=", bass_level, ", baseammo=", bass_baseammo, ", damage=", bass_damage, ", BassTimer started, running=", !BassTimer.is_stopped())
			else:
				push_error("BassTimer or BassAttackTimer is null for bass2")
		"bass3":
			bass_level = 3
			bass_baseammo += 1
			bass_speed += 50
			if BassTimer and BassAttackTimer:
				BassTimer.start()
				#print("🔊 [BASS DEBUG] Upgraded to bass3, bass_level=", bass_level, ", baseammo=", bass_baseammo, ", speed=", bass_speed, ", BassTimer started, running=", !BassTimer.is_stopped())
			else:
				push_error("BassTimer or BassAttackTimer is null for bass3")
		"bass4":
			bass_level = 4
			bass_baseammo += 2
			bass_damage += 2
			bass_speed += 100
			if BassTimer and BassAttackTimer:
				BassTimer.start()
				#print("🔊 [BASS DEBUG] Upgraded to bass4, bass_level=", bass_level, ", baseammo=", bass_baseammo, ", damage=", bass_damage, ", speed=", bass_speed, ", BassTimer started, running=", !BassTimer.is_stopped())
			else:
				push_error("BassTimer or BassAttackTimer is null for bass4")
		"ampwave1":
			amp_wave_level = 1
			amp_wave_baseammo = 1
			if AmpWaveTimer and AmpWaveAttackTimer:
				AmpWaveTimer.start()
				#print("🔊 [AMP DEBUG] Upgraded to ampwave1, amp_wave_level=", amp_wave_level, ", baseammo=", amp_wave_baseammo, ", AmpWaveTimer started, running=", !AmpWaveTimer.is_stopped())
			else:
				push_error("AmpWaveTimer or AmpWaveAttackTimer is null for ampwave1")
		"ampwave2":
			amp_wave_level = 2
			amp_wave_baseammo = 1
			if AmpWaveTimer and AmpWaveAttackTimer:
				AmpWaveTimer.start()
				#print("🔊 [AMP DEBUG] Upgraded to ampwave2, amp_wave_level=", amp_wave_level, ", baseammo=", amp_wave_baseammo, ", AmpWaveTimer started, running=", !AmpWaveTimer.is_stopped())
			else:
				push_error("AmpWaveTimer or AmpWaveAttackTimer is null for ampwave2")
		"ampwave3":
			amp_wave_level = 3
			amp_wave_baseammo = 1
			if AmpWaveTimer and AmpWaveAttackTimer:
				AmpWaveTimer.start()
				#print("🔊 [AMP DEBUG] Upgraded to ampwave3, amp_wave_level=", amp_wave_level, ", baseammo=", amp_wave_baseammo, ", AmpWaveTimer started, running=", !AmpWaveTimer.is_stopped())
			else:
				push_error("AmpWaveTimer or AmpWaveAttackTimer is null for ampwave3")
		"ampwave4":
			amp_wave_level = 4
			amp_wave_baseammo = 1
			if AmpWaveTimer and AmpWaveAttackTimer:
				AmpWaveTimer.start()
				#print("🔊 [AMP DEBUG] Upgraded to ampwave4, amp_wave_level=", amp_wave_level, ", baseammo=", amp_wave_baseammo, ", AmpWaveTimer started, running=", !AmpWaveTimer.is_stopped())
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
		"corpse_rain1":
			corpse_rain_level = 1
			corpse_rain_baseammo = 5
			corpse_rain_attackspeed = 2.0
			corpse_rain_damage = 2
			if CorpseRainTimer and CorpseRainAttackTimer:
				CorpseRainTimer.start()
				#print("💀 [CORPSE DEBUG] Upgraded to corpse_rain1, corpse_rain_level=", corpse_rain_level, ", baseammo=", corpse_rain_baseammo, ", attackspeed=", corpse_rain_attackspeed, ", damage=", corpse_rain_damage, ", CorpseRainTimer started, running=", !CorpseRainTimer.is_stopped())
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
				#print("💀 [CORPSE DEBUG] Upgraded to corpse_rain2, corpse_rain_level=", corpse_rain_level, ", baseammo=", corpse_rain_baseammo, ", attackspeed=", corpse_rain_attackspeed, ", damage=", corpse_rain_damage, ", CorpseRainTimer started, running=", !CorpseRainTimer.is_stopped())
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
				#print("💀 [CORPSE DEBUG] Upgraded to corpse_rain3, corpse_rain_level=", corpse_rain_level, ", baseammo=", corpse_rain_baseammo, ", attackspeed=", corpse_rain_attackspeed, ", damage=", corpse_rain_damage, ", CorpseRainTimer started, running=", !CorpseRainTimer.is_stopped())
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
				#print("💀 [CORPSE DEBUG] Upgraded to corpse_rain4, corpse_rain_level=", corpse_rain_level, ", baseammo=", corpse_rain_baseammo, ", attackspeed=", corpse_rain_attackspeed, ", damage=", corpse_rain_damage, ", CorpseRainTimer started, running=", !CorpseRainTimer.is_stopped())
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
			damage_multiplier += 0.10
		"shred_drive1", "shred_drive2", "shred_drive3", "shred_drive4", "shred_drive5":
			projectile_speed_multiplier += 0.10
		"resonance_pedal1", "resonance_pedal2", "resonance_pedal3", "resonance_pedal4", "resonance_pedal5":
			effect_duration_multiplier += 0.10
		"stage_magnet1", "stage_magnet2", "stage_magnet3", "stage_magnet4", "stage_magnet5":
			pickup_radius_bonus += 20.0
			_update_pickup_radius()
		"blood_oath1", "blood_oath2", "blood_oath3", "blood_oath4", "blood_oath5":
			hp_regen_per_sec += 0.5
		"xp_booster1", "xp_booster2", "xp_booster3", "xp_booster4", "xp_booster5":
			xp_multiplier += 0.10
		"iron_will1", "iron_will2", "iron_will3", "iron_will4", "iron_will5":
			maxhp = int(round(maxhp * 1.2))
			hp = min(hp, maxhp)
		"armor1", "armor2", "armor3", "armor4":
			armor += 1
		"speed1", "speed2", "speed3", "speed4":
			movement_speed += 20.0
		"tome1", "tome2", "tome3", "tome4":
			spell_size += 0.10
		"scroll1", "scroll2", "scroll3", "scroll4":
			spell_cooldown += 0.05
		"ring1", "ring2":
			additional_attacks += 1
		"food":
			hp += 20
			hp = clamp(hp, 0, maxhp)

	adjust_gui_collection(upgrade)
	attack()
	var option_children = upgradeOptions.get_children()
	for i in option_children:
		i.queue_free()
	upgrade_options.clear()
	collected_upgrades.append(upgrade)
	levelPanel.visible = false
	levelPanel.offset_left = 800.0
	levelPanel.offset_top = 50.0
	get_tree().paused = false
	attack()
	calculate_experience(0)


# Helper: strip trailing digits from upgrade/weapon id to get the base family name
func _base_name(src: String) -> String:
	var b := src
	while b.length() > 0:
		var last_idx = b.length() - 1
		var ch = b.substr(last_idx, 1)
		if ch >= "0" and ch <= "9":
			b = b.substr(0, last_idx)
		else:
			break
	return b

func _level_suffix(src: String) -> int:
	var digits := ""
	for i in range(src.length() - 1, -1, -1):
		var ch := src.substr(i, 1)
		if ch >= "0" and ch <= "9":
			digits = ch + digits
		else:
			break
	if digits == "":
		return 0
	return int(digits)


# Try to update an existing child in `container` that matches `base`.
func _try_update_container(container: Node, base: String, upgrade: String) -> bool:
	for child in container.get_children():
		var u = null
		if child and child.has_method("get"):
			u = child.get("upgrade")
		if u != null and _base_name(u) == base:
			# update stored upgrade id and icon
			if child.has_method("set"):
				child.set("upgrade", upgrade)
			if child.has_node("ItemTexture"):
				child.get_node("ItemTexture").texture = load(UpgradeDb.UPGRADES[upgrade]["icon"])
			return true
	return false


# Count distinct bases already owned in a container
func _owned_bases_count(container: Node) -> int:
	var owned := {}
	for child in container.get_children():
		var u = null
		if child and child.has_method("get"):
			u = child.get("upgrade")
		if u != null:
			owned[_base_name(u)] = true
	return owned.keys().size()


func get_random_item():
	var dblist = []

	# Count distinct collected weapon / upgrade bases so we can enforce caps
	var owned_weapon_bases := {}
	var owned_upgrade_bases := {}
	
	# Convert arrays to dictionaries for O(1) lookup instead of O(n)
	var collected_set := {}
	for u in collected_upgrades:
		collected_set[u] = true
		if UpgradeDb.UPGRADES.has(u):
			var t = UpgradeDb.UPGRADES[u]["type"]
			var base = _base_name(u)
			if t == "weapon":
				owned_weapon_bases[base] = true
			elif t == "upgrade":
				owned_upgrade_bases[base] = true
	
	var options_set := {}
	for o in upgrade_options:
		options_set[o] = true

	var weapon_count = owned_weapon_bases.keys().size()
	var upgrade_count = owned_upgrade_bases.keys().size()

	for i in UpgradeDb.UPGRADES:
		if collected_set.has(i):
			# already owned full entry (skip)
			pass
		elif options_set.has(i):
			pass
		elif UpgradeDb.UPGRADES[i]["type"] == "item":
			pass
		elif UpgradeDb.UPGRADES[i]["prerequisite"].size() > 0:
			var to_add = true
			for n in UpgradeDb.UPGRADES[i]["prerequisite"]:
				if not collected_set.has(n):
					to_add = false
					break  # Early exit on first missing prerequisite
			if to_add:
				# enforce caps: don't offer a brand-new weapon/upgrade if cap reached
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

func debug_add_full_upgrade(base: String, kind: String) -> void:
	if not UpgradeDb or not UpgradeDb.UPGRADES:
		return
	var owned_weapon_bases := {}
	var owned_upgrade_bases := {}
	for u in collected_upgrades:
		if UpgradeDb.UPGRADES.has(u):
			var typ: String = String(UpgradeDb.UPGRADES[u].get("type", ""))
			var b := _base_name(u)
			if typ == "weapon":
				owned_weapon_bases[b] = true
			elif typ == "upgrade":
				owned_upgrade_bases[b] = true
	if kind == "weapon" and not owned_weapon_bases.has(base) and owned_weapon_bases.keys().size() >= 6:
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
	chain.sort_custom(func(a, b):
		return _level_suffix(a) < _level_suffix(b)
	)
	var owned_level := 0
	for u in collected_upgrades:
		if _base_name(u) == base:
			owned_level = max(owned_level, _level_suffix(u))
	for entry in chain:
		var lvl := _level_suffix(entry)
		if lvl > owned_level:
			upgrade_character(entry)
			owned_level = lvl


func change_time(argtime = 0):
	time = argtime
	var get_m = int(time / 60.0)
	var get_s = time % 60
	if get_m < 10:
		get_m = str(0, get_m)
	if get_s < 10:
		get_s = str(0, get_s)
	lblTimer.text = str(get_m, ":", get_s)


func adjust_gui_collection(upgrade):
	if _is_quitting or not is_inside_tree():
		return
	if typeof(upgrade) != TYPE_STRING:
		return
	# Defensive: avoid hard errors if the autoload isn't ready or an invalid id sneaks through.
	if typeof(UpgradeDb) != TYPE_OBJECT:
		return
	if UpgradeDb == null:
		return
	if not UpgradeDb.UPGRADES.has(upgrade):
		return
	var data: Dictionary = UpgradeDb.UPGRADES[upgrade]
	var get_type: String = String(data.get("type", ""))
	if get_type == "item":
		return

	var base = _base_name(upgrade)

	if get_type == "weapon":
		# Update existing container for this weapon base if present
		if _try_update_container(collectedWeapons, base, upgrade):
			return
		# Enforce cap of 6 distinct weapon bases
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
		# Enforce cap of 6 distinct passive upgrades
		if _owned_bases_count(collectedUpgrades) >= 6:
			return
		var new_item2 = itemContainer.instantiate()
		collectedUpgrades.add_child(new_item2)
		if new_item2.has_method("set_upgrade"):
			new_item2.set_upgrade(upgrade)


func death():
	# Delay to allow boss queue_free() to complete
	await get_tree().create_timer(0.1).timeout
	var enemies = get_tree().get_nodes_in_group("enemy")
	var boss_alive = false
	for enemy in enemies:
		if enemy.scene_file_path in [
			"res://Enemy/death18.tscn",  # world.tscn boss
			"res://Enemy/black18.tscn",  # level2.tscn boss
			"res://Enemy/enemy18.tscn",  # level3.tscn boss
			"res://Enemy/doom18.tscn",
			"res://Enemy/glam18.tscn",
			"res://Enemy/folk18.tscn",
			"res://Enemy/prog18.tscn",
			"res://Enemy/indus18.tscn",
			"res://Enemy/nu18.tscn",
			"res://Enemy/power18.tscn",
			"res://Enemy/punk18.tscn" 
		]:
			boss_alive = true
			break
	if time >= 1180 and not boss_alive:
		_on_boss_defeated()
	elif time >= 1200:
		_on_boss_defeated()
	else:
		_show_defeat_screen()


func _on_spawner_changetime(_time: int):
	if _time == 1180:
		var enemies = get_tree().get_nodes_in_group("enemy")
		for enemy in enemies:
			if enemy.has_signal("boss_defeated") and not enemy.boss_defeated.is_connected(_on_boss_defeated):
				enemy.boss_defeated.connect(_on_boss_defeated)
				#print("Connected boss_defeated signal for enemy at time=1180: ", enemy.scene_file_path)


func _on_boss_defeated():
	_show_victory_screen()


func _show_defeat_screen() -> void:
	get_tree().paused = true
	_stop_stage_music()
	
	# Setup the result label with pulsing "DEFEAT" text
	lblResult.text = "DEFEAT"
	lblResult.add_theme_font_override("font", METAL_FONT)
	lblResult.add_theme_font_size_override("font_size", 64)
	lblResult.add_theme_color_override("font_color", DARK_RED)
	lblResult.add_theme_color_override("font_outline_color", OUTLINE_DARK)
	lblResult.add_theme_constant_override("outline_size", 6)
	
	# Hide the quit/menu button initially
	if btnMenu:
		btnMenu.visible = false
		btnMenu.text = "Quit"
	
	# Position the death panel near the top center (it was previously off-screen).
	deathPanel.visible = true
	deathPanel.anchor_left = 0.5
	deathPanel.anchor_right = 0.5
	deathPanel.anchor_top = 0.0
	deathPanel.anchor_bottom = 0.0
	deathPanel.offset_left = -240.0
	deathPanel.offset_right = 240.0
	deathPanel.offset_top = 20.0
	deathPanel.offset_bottom = 160.0
	if btnMenu:
		btnMenu.anchor_left = 0.5
		btnMenu.anchor_right = 0.5
		btnMenu.anchor_top = 0.0
		btnMenu.anchor_bottom = 0.0
		btnMenu.offset_left = -70.0
		btnMenu.offset_right = 70.0
		btnMenu.offset_top = 100.0
		btnMenu.offset_bottom = 135.0
	
	# Start pulsing animation
	_start_result_pulse()
	
	# Play fail sound and connect to show button after
	if not sndLose.finished.is_connected(_on_result_sound_finished):
		sndLose.finished.connect(_on_result_sound_finished, CONNECT_ONE_SHOT)
	sndLose.play()


func _show_victory_screen() -> void:
	get_tree().paused = true
	_stop_stage_music()
	
	# Setup the result label with pulsing "VICTORY!" text
	lblResult.text = "VICTORY!"
	lblResult.add_theme_font_override("font", METAL_FONT)
	lblResult.add_theme_font_size_override("font_size", 64)
	lblResult.add_theme_color_override("font_color", DARK_RED)
	lblResult.add_theme_color_override("font_outline_color", OUTLINE_DARK)
	lblResult.add_theme_constant_override("outline_size", 6)
	
	# Hide the menu button initially
	if btnMenu:
		btnMenu.visible = false
		btnMenu.text = "Menu"
	
	# Position the panel near the top center (ensure it's on-screen)
	deathPanel.visible = true
	deathPanel.anchor_left = 0.5
	deathPanel.anchor_right = 0.5
	deathPanel.anchor_top = 0.0
	deathPanel.anchor_bottom = 0.0
	deathPanel.offset_left = -240.0
	deathPanel.offset_right = 240.0
	deathPanel.offset_top = 20.0
	deathPanel.offset_bottom = 160.0
	if btnMenu:
		btnMenu.anchor_left = 0.5
		btnMenu.anchor_right = 0.5
		btnMenu.anchor_top = 0.0
		btnMenu.anchor_bottom = 0.0
		btnMenu.offset_left = -70.0
		btnMenu.offset_right = 70.0
		btnMenu.offset_top = 100.0
		btnMenu.offset_bottom = 135.0
	
	# Start pulsing animation
	_start_result_pulse()
	
	# Play victory sound and connect to show button after
	if not sndVictory.finished.is_connected(_on_result_sound_finished):
		sndVictory.finished.connect(_on_result_sound_finished, CONNECT_ONE_SHOT)
	sndVictory.play()
	
	# Play character outro voice
	_play_voice("outro")


func _start_result_pulse() -> void:
	if result_pulse_tween and result_pulse_tween.is_valid():
		result_pulse_tween.kill()
	
	lblResult.pivot_offset = lblResult.size / 2
	result_pulse_tween = create_tween().set_loops()
	result_pulse_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	result_pulse_tween.tween_property(lblResult, "scale", Vector2(1.12, 1.12), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	result_pulse_tween.tween_property(lblResult, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_result_sound_finished() -> void:
	# Stop pulsing
	if result_pulse_tween and result_pulse_tween.is_valid():
		result_pulse_tween.kill()
		result_pulse_tween = null
	
	# Show the menu button
	if btnMenu:
		btnMenu.visible = true
		# Fade in the button
		btnMenu.modulate.a = 0.0
		var btn_tween = create_tween()
		btn_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		btn_tween.tween_property(btnMenu, "modulate:a", 1.0, 0.5)


func _on_btn_menu_click_end():
	get_tree().paused = false
	# Disable processing to prevent _physics_process during scene change
	process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().change_scene_to_file("res://TitleScreen/menu.tscn")


func _on_RazorTimer_timeout() -> void:
	#–– do nothing if weapon not unlocked
	if razor_level == 0:
		return

	# refill this volley’s ammo
	razor_ammo = razor_picks_per_volley

	# ——— force burst cooldown per level ———
	var volley_waits = {
		1: 1.0,  # level 1 → 1.0 s between volleys
		2: 0.9,  # level 2 → 0.9 s
		3: 0.8,  # level 3 → 0.8 s
		4: 0.7   # level 4 → 0.7 s
	}
	RazorTimer.wait_time = volley_waits[razor_level]

	# ——— lock inter‐shot spacing at 0.1 s for every level ———
	RazorAttackTimer.wait_time = 0.1

	# start spitting out the picks
	RazorAttackTimer.start()

func _on_RazorAttackTimer_timeout() -> void:
	#–– stop if volley spent
	if razor_ammo <= 0:
		RazorAttackTimer.stop()
		return

	# which shot in this volley (0 .. N-1)
	var shot_index = razor_picks_per_volley - razor_ammo

	# instantiate pick
	var pick = RazorPickScene.instantiate() as Area2D
	pick.camera_path = camera2d.get_path()

	# ——— level-based damage & piercing ———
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

# ——— small fan-out around last_movement ———
	var base_dir = last_movement.normalized()
	var spread_degrees = 8                                    # ±4° cone
	var total = mini(max(razor_picks_per_volley + additional_attacks - 1, 1), MAX_RAZOR_AMMO)
	var t = float(shot_index) / total                         # evenly 0→1
	var angle_offset = deg_to_rad(-spread_degrees/2.0 + t * spread_degrees)
	var shot_dir = base_dir.rotated(angle_offset)
	# ——— spawn at one of three offsets perpendicular to aim ———
	var perp = Vector2(-base_dir.y, base_dir.x)    # 90°-rotated last_movement
	var distances = [-8, 0, 8]                     # tweak these magnitudes
	var idx = shot_index % distances.size()        # cycles 0→1→2→0…
	var spawn_pos = global_position + perp * distances[idx]

	# ——— add to scene & fire ———
	get_tree().current_scene.add_child(pick)
	pick.global_position = spawn_pos
	pick.level = razor_level
	pick.initialize(shot_dir, shot_index)

	#–– consume ammo & stop when done
	razor_ammo -= 1
	if razor_ammo <= 0:
		RazorAttackTimer.stop()

func _on_RuneAxeTimer_timeout() -> void:
	# refill count to exactly level
	runeAxe_slices = runeAxe_level

	# same cooldown between volleys regardless of level
	RuneAxeTimer.wait_time = 1.5
	RuneAxeTimer.start()

	# kick off the per-slice firing
	RuneAxeAttackTimer.wait_time = runeAxe_volley_delay
	RuneAxeAttackTimer.start()

func _on_RuneAxeAttackTimer_timeout() -> void:
	if runeAxe_slices <= 0:
		RuneAxeAttackTimer.stop()
		return

	# instantiate & parent under player so position is local
	var slice = runeAxe_scene.instantiate() as RuneAxeSlice
	add_child(slice)
	slice.position = AXE_SPAWN_OFFSET
	slice.damage = 2 + runeAxe_level

	# calculate which swing this is (1-based)
	var swings_done = runeAxe_level - runeAxe_slices + 1

	# odd swings → RIGHT, even swings → LEFT
	var dir = RuneAxeSlice.SwingDir.RIGHT if (swings_done % 2) == 1 else RuneAxeSlice.SwingDir.LEFT
	
	slice.start_swing(dir)

	runeAxe_slices -= 1


func _on_TrebleTimer_timeout() -> void:
	if treble_level == 0:
		return
	treble_ammo = mini(treble_baseammo + additional_attacks, MAX_TREBLE_AMMO)
	#print("🔊 [TREBLE DEBUG] TrebleTimer timeout, refilling ammo to ", treble_ammo, ", treble_level=", treble_level, ", TrebleTimer running=", !TrebleTimer.is_stopped())
	TrebleAttackTimer.start()


func _on_TrebleAttackTimer_timeout() -> void:
	if treble_ammo > 0:
		var treble_attack = treble_scene.instantiate()
		treble_attack.camera_path = camera2d.get_path()
		treble_attack.level = treble_level
		treble_attack.damage = treble_damage
		treble_attack.speed = treble_speed
		treble_attack.global_position = global_position
		get_tree().current_scene.add_child(treble_attack)
		treble_ammo -= 1
		#print("🔊 [TREBLE DEBUG] TrebleAttackTimer timeout, spawned treble, ammo left=", treble_ammo, ", level=", treble_level, ", position=", treble_attack.global_position)
		if treble_ammo > 0:
			TrebleAttackTimer.start()
		else:
			TrebleAttackTimer.stop()
	else:
		TrebleAttackTimer.stop()
		#print("🔊 [TREBLE DEBUG] TrebleAttackTimer timeout, no ammo, stopping timer")


func _on_BassTimer_timeout() -> void:
	if bass_level == 0:
		return
	bass_ammo = mini(bass_baseammo + additional_attacks, MAX_BASS_AMMO)
	#print("🔊 [BASS DEBUG] BassTimer timeout, refilling ammo to ", bass_ammo, ", bass_level=", bass_level, ", BassTimer running=", !BassTimer.is_stopped())
	BassAttackTimer.start()


func _on_BassAttackTimer_timeout() -> void:
	if bass_ammo > 0:
		var bass_attack = bass_scene.instantiate()
		bass_attack.camera_path = camera2d.get_path()
		bass_attack.level = bass_level
		bass_attack.damage = bass_damage
		bass_attack.speed = bass_speed
		bass_attack.global_position = global_position
		get_tree().current_scene.add_child(bass_attack)
		bass_ammo -= 1
		#print("🔊 [BASS DEBUG] BassAttackTimer timeout, spawned bass, ammo left=", bass_ammo, ", level=", bass_level, ", position=", bass_attack.global_position)
		if bass_ammo > 0:
			BassAttackTimer.start()
		else:
			BassAttackTimer.stop()
	else:
		BassAttackTimer.stop()
		#print("🔊 [BASS DEBUG] BassAttackTimer timeout, no ammo, stopping timer")


func _on_AmpWaveTimer_timeout() -> void:
	if amp_wave_level == 0:
		return
	amp_wave_ammo = amp_wave_baseammo  # No additional_attacks - too OP
	AmpWaveAttackTimer.start()


func _on_AmpWaveAttackTimer_timeout() -> void:
	if amp_wave_ammo > 0:
		var amp_wave_attack = amp_wave_scene.instantiate()
		amp_wave_attack.global_position = global_position
		amp_wave_attack.level = amp_wave_level
		get_parent().add_child(amp_wave_attack)
		amp_wave_ammo -= 1
		#print("🔊 [AMP DEBUG] AmpWaveAttackTimer timeout, spawned AmpWave, ammo left=", amp_wave_ammo, ", level=", amp_wave_level, ", position=", amp_wave_attack.global_position)
		if amp_wave_ammo > 0:
			AmpWaveAttackTimer.start()
		else:
			AmpWaveAttackTimer.stop()

func _on_RebellionTimer_timeout() -> void:
	if rebellion_level == 0:
		return
	rebellion_ammo = rebellion_baseammo
	RebellionAttackTimer.start()

func _on_RebellionAttackTimer_timeout() -> void:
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

func _on_bomb_banger_timer_timeout() -> void:
	bomb_banger_ammo = bomb_banger_baseammo  # No additional_attacks - too OP
	BombBangerAttackTimer.start()

func _cap_bomb_bangers(max_allowed: int) -> void:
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
	# Detonate the oldest one immediately.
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

func _on_bomb_banger_attack_timer_timeout() -> void:
	if bomb_banger_ammo <= 0:
		BombBangerAttackTimer.stop()
		return

	# Cap active bangers so they don't pile up off-enemy.
	_cap_bomb_bangers(bomb_banger_baseammo)

	var bomb = bomb_banger_scene.instantiate()
	bomb.global_position = global_position
	bomb.level = bomb_banger_level
	get_parent().add_child(bomb)

	bomb_banger_ammo -= 1

# Bone Smash
# -------------------------
func _on_bone_smash_timer_timeout() -> void:
	bone_smash_ammo = mini(bone_smash_baseammo + additional_attacks, MAX_BONE_SMASH_AMMO)
	BoneSmashAttackTimer.start()

func _on_bone_smash_attack_timer_timeout() -> void:
	if bone_smash_ammo <= 0:
		BoneSmashAttackTimer.stop()
		return

	var target = _pick_enemy_pos_in_view_or_fallback()

	var smash = bone_smash_scene.instantiate()
	# bone_smash moves DOWN only: spawn above the target, but keep the spawn within the current viewport
	var viewport := get_viewport()
	var view_size: Vector2 = viewport.get_visible_rect().size if viewport else get_viewport_rect().size
	var cam: Camera2D = camera2d if camera2d else (viewport.get_camera_2d() if viewport else null)
	var top_y: float = target.y - 420.0
	if cam:
		var zoomed := view_size * cam.zoom
		top_y = max(top_y, cam.global_position.y - zoomed.y * 0.5 + 10.0)
	smash.global_position = Vector2(target.x, top_y)
	smash.target_position = target
	smash.level = bone_smash_level
	smash.damage = bone_smash_damage
	smash.speed = bone_smash_speed
	get_parent().add_child(smash)

	bone_smash_ammo -= 1

func _on_CorpseRainTimer_timeout() -> void:
	if corpse_rain_level == 0:
		return
	corpse_rain_ammo = mini(corpse_rain_baseammo + additional_attacks, MAX_CORPSE_RAIN_AMMO)
	#print("💀 [CORPSE DEBUG] CorpseRainTimer timeout, refilling ammo to ", corpse_rain_ammo, ", corpse_rain_level=", corpse_rain_level)
	CorpseRainAttackTimer.start()

func _on_CorpseRainAttackTimer_timeout() -> void:
	if corpse_rain_ammo > 0:
		var sprite_types = ["head", "arm", "foot", "torso", "hand"]
		var sprite_type = sprite_types[corpse_rain_ammo - 1] if corpse_rain_ammo <= 5 else sprite_types[randi() % 5]
		var corpse_rain_attack = corpse_rain_scene.instantiate()
		corpse_rain_attack.sprite_type = sprite_type
		corpse_rain_attack.level = corpse_rain_level
		corpse_rain_attack.damage = corpse_rain_damage
		
		# Random x-position within viewport
		var viewport_rect = camera2d.get_viewport_rect()
		var camera_pos = camera2d.global_position
		var spawn_x = camera_pos.x - viewport_rect.size.x / 2 + randf() * viewport_rect.size.x
		var spawn_y = camera_pos.y - viewport_rect.size.y / 2 - 50  # Above top of screen
		corpse_rain_attack.global_position = Vector2(spawn_x, spawn_y)
		
		get_parent().add_child(corpse_rain_attack)
		corpse_rain_ammo -= 1
		#print("💀 [CORPSE DEBUG] CorpseRainAttackTimer timeout, spawned ", sprite_type, ", ammo left=", corpse_rain_ammo, ", level=", corpse_rain_level, ", position=", corpse_rain_attack.global_position)
		if corpse_rain_ammo > 0:
			CorpseRainAttackTimer.start()
		else:
			CorpseRainAttackTimer.stop()
	else:
		CorpseRainAttackTimer.stop()
		#print("💀 [CORPSE DEBUG] CorpseRainAttackTimer timeout, no ammo, stopping timer")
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
