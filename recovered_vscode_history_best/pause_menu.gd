extends Control

signal resume_requested
signal quit_requested

@onready var background: TextureRect = $Background
@onready var buttons_container: HBoxContainer = $ButtonsContainer
@onready var btn_resume: Button = $ButtonsContainer/BtnResume
@onready var btn_quit: Button = $ButtonsContainer/BtnQuit

# Stat labels - Player Stats (left column)
@onready var lbl_attack_power: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblAttackPower
@onready var lbl_area: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblArea
@onready var lbl_cooldown: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblCooldown
@onready var lbl_speed: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblSpeed
@onready var lbl_projectile_speed: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblProjectileSpeed
@onready var lbl_luck: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblLuck
@onready var lbl_crit_chance: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblCritChance
@onready var lbl_crit_damage: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblCritDamage
@onready var lbl_armor: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblArmor
@onready var lbl_hp_regen: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblHpRegen
@onready var lbl_xp_bonus: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblXpBonus
@onready var lbl_pickup_radius: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblPickupRadius
@onready var lbl_max_hp: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblMaxHp
@onready var lbl_duration: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblDuration
@onready var lbl_gold_bonus: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblGoldBonus
@onready var lbl_amount: Label = $MainContainer/LeftColumn/StatsPanel/StatsVBox/StatsGrid/LblAmount

# Stat labels - Combat Stats (right column)
@onready var lbl_enemies_killed: Label = $MainContainer/RightColumn/CombatPanel/CombatVBox/CombatGrid/LblEnemiesKilled
@onready var lbl_containers_smashed: Label = $MainContainer/RightColumn/CombatPanel/CombatVBox/CombatGrid/LblContainersSmashed
@onready var lbl_coins_collected: Label = $MainContainer/RightColumn/CombatPanel/CombatVBox/CombatGrid/LblCoinsCollected
@onready var lbl_damage_dealt: Label = $MainContainer/RightColumn/CombatPanel/CombatVBox/CombatGrid/LblDamageDealt

# Optional label (only present if you add it to the scene)
@onready var lbl_enemy_count: Label = get_node_or_null("MainContainer/RightColumn/CombatPanel/CombatVBox/CombatGrid/LblEnemyCount") as Label

# Weapon damage container (right column)
@onready var weapon_damage_list: VBoxContainer = $MainContainer/RightColumn/WeaponsPanel/WeaponsVBox/WeaponsList

# Tracking variables (static so they persist)
static var enemies_killed: int = 0
static var containers_smashed: int = 0
static var coins_collected: int = 0
static var total_damage_dealt: int = 0
static var weapon_damage: Dictionary = {}  # weapon_name -> damage dealt

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	if btn_resume:
		btn_resume.pressed.connect(_on_resume_pressed)
	if btn_quit:
		btn_quit.pressed.connect(_on_quit_pressed)
	_set_buttons_focusable(false)

func _unhandled_input(event: InputEvent) -> void:
	# Support controller B / ESC to close the pause menu.
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		resume_requested.emit()

func open() -> void:
	visible = true
	_update_stats()
	_set_buttons_focusable(true)
	if btn_resume:
		btn_resume.grab_focus()

func close() -> void:
	visible = false
	_set_buttons_focusable(false)
	# If something inside the pause menu had focus, release it.
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner and is_ancestor_of(focus_owner):
		get_viewport().gui_release_focus()


func _set_buttons_focusable(enabled: bool) -> void:
	var mode := Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if btn_resume:
		btn_resume.focus_mode = mode
	if btn_quit:
		btn_quit.focus_mode = mode

func _update_stats() -> void:
	var player = _get_player()
	if not player:
		return
	
	# Player Stats - These reflect character traits + meta upgrades + in-game upgrades
	if lbl_attack_power:
		var power = player.damage_multiplier if "damage_multiplier" in player else 1.0
		var power_pct = int(power * 100)
		lbl_attack_power.text = str(power_pct) + "%"
		# Color based on whether it's above or below 100%
		if power_pct > 100:
			lbl_attack_power.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		elif power_pct < 100:
			lbl_attack_power.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
		else:
			lbl_attack_power.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	
	if lbl_enemy_count:
		# Optional: show active vs total enemy counts (helps validate active-area enemy cap)
		var total_enemies := get_tree().get_nodes_in_group("enemy").size()
		var active_enemies := total_enemies
		var spawner = get_tree().get_first_node_in_group("enemy_spawner")
		if spawner and spawner.has_method("_get_active_enemy_count"):
			active_enemies = int(spawner.call("_get_active_enemy_count"))
		lbl_enemy_count.text = "%d (active) / %d (total)" % [active_enemies, total_enemies]
	
	if lbl_area:
		var area = player.spell_size if "spell_size" in player else 0.0
		var area_pct = int(area * 100)
		if area_pct >= 0:
			lbl_area.text = "+" + str(area_pct) + "%"
			lbl_area.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		else:
			lbl_area.text = str(area_pct) + "%"
			lbl_area.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
	
	if lbl_cooldown:
		var cd = player.spell_cooldown if "spell_cooldown" in player else 0.0
		var cd_pct = int(cd * 100)
		# Positive spell_cooldown = faster attacks (good), negative = slower (bad)
		if cd_pct >= 0:
			lbl_cooldown.text = "-" + str(cd_pct) + "%"
			lbl_cooldown.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		else:
			lbl_cooldown.text = "+" + str(abs(cd_pct)) + "%"
			lbl_cooldown.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
	
	if lbl_speed:
		var spd = player.movement_speed if "movement_speed" in player else 60.0
		lbl_speed.text = str(int(spd))
		# Color based on base speed of 60
		if spd > 60:
			lbl_speed.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		elif spd < 60:
			lbl_speed.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
		else:
			lbl_speed.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	
	if lbl_projectile_speed:
		var proj_spd_mult: float = player.projectile_speed_multiplier if "projectile_speed_multiplier" in player else 1.0
		var proj_spd_pct: int = int(proj_spd_mult * 100.0)
		lbl_projectile_speed.text = str(proj_spd_pct) + "%"
		# Color based on whether it's above or below 100%
		if proj_spd_pct > 100:
			lbl_projectile_speed.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		elif proj_spd_pct < 100:
			lbl_projectile_speed.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
		else:
			lbl_projectile_speed.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))

	if lbl_luck:
		var luck_val: float = 0.25
		if player.has_method("get_effective_luck"):
			luck_val = float(player.get_effective_luck())
		elif "luck_base" in player:
			luck_val = float(player.luck_base)
			if "luck_run_bonus" in player:
				luck_val += float(player.luck_run_bonus)
		luck_val = clamp(luck_val, 0.0, 1.0)
		var luck_pct: int = int(luck_val * 100.0)
		lbl_luck.text = str(luck_pct) + "%"
		if luck_pct > 25:
			lbl_luck.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		elif luck_pct < 25:
			lbl_luck.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
		else:
			lbl_luck.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))

	if lbl_crit_chance:
		var cc: float = 0.0
		if player.has_method("get_effective_crit_chance"):
			cc = float(player.get_effective_crit_chance())
		elif "crit_chance" in player:
			cc = float(player.crit_chance)
		cc = clamp(cc, 0.0, 1.0)
		lbl_crit_chance.text = str(int(round(cc * 100.0))) + "%"
		if cc >= 0.15:
			lbl_crit_chance.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		else:
			lbl_crit_chance.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))

	if lbl_crit_damage:
		var cd: float = 1.5
		if player.has_method("get_effective_crit_damage_multiplier"):
			cd = float(player.get_effective_crit_damage_multiplier())
		elif "crit_damage_multiplier" in player:
			cd = float(player.crit_damage_multiplier)
		cd = max(cd, 0.0)
		lbl_crit_damage.text = str(int(round(cd * 100.0))) + "%"
		if cd > 1.5:
			lbl_crit_damage.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		elif cd < 1.5:
			lbl_crit_damage.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
		else:
			lbl_crit_damage.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	
	if lbl_armor:
		var arm = player.armor if "armor" in player else 0
		lbl_armor.text = str(arm)
		if arm > 0:
			lbl_armor.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		else:
			lbl_armor.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	
	if lbl_hp_regen:
		var regen = player.hp_regen_per_sec if "hp_regen_per_sec" in player else 0.0
		lbl_hp_regen.text = str(snapped(regen, 0.1)) + "/s"
		if regen > 0:
			lbl_hp_regen.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		else:
			lbl_hp_regen.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	
	if lbl_xp_bonus:
		var xp = player.xp_multiplier if "xp_multiplier" in player else 1.0
		var xp_pct = int((xp - 1.0) * 100)
		if xp_pct >= 0:
			lbl_xp_bonus.text = "+" + str(xp_pct) + "%"
			lbl_xp_bonus.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		else:
			lbl_xp_bonus.text = str(xp_pct) + "%"
			lbl_xp_bonus.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
	
	if lbl_pickup_radius:
		var radius = player.pickup_radius_bonus if "pickup_radius_bonus" in player else 0.0
		if radius >= 0:
			lbl_pickup_radius.text = "+" + str(int(radius))
			lbl_pickup_radius.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		else:
			lbl_pickup_radius.text = str(int(radius))
			lbl_pickup_radius.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
	
	if lbl_max_hp:
		var max_hp = player.maxhp if "maxhp" in player else 80
		lbl_max_hp.text = str(max_hp)
		# Color based on base HP of 80
		if max_hp > 80:
			lbl_max_hp.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		elif max_hp < 80:
			lbl_max_hp.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
		else:
			lbl_max_hp.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	
	if lbl_duration:
		var duration = player.effect_duration_multiplier if "effect_duration_multiplier" in player else 1.0
		var duration_pct = int((duration - 1.0) * 100)
		if duration_pct >= 0:
			lbl_duration.text = "+" + str(duration_pct) + "%"
			lbl_duration.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		else:
			lbl_duration.text = str(duration_pct) + "%"
			lbl_duration.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))
	
	if lbl_gold_bonus:
		var gold = player.gold_multiplier if "gold_multiplier" in player else 1.0
		var gold_pct = int((gold - 1.0) * 100)
		if gold_pct > 0:
			lbl_gold_bonus.text = "+" + str(gold_pct) + "%"
			lbl_gold_bonus.add_theme_color_override("font_color", Color(1, 0.85, 0, 1))
		else:
			lbl_gold_bonus.text = "+0%"
			lbl_gold_bonus.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	
	if lbl_amount:
		var amount = player.additional_attacks if "additional_attacks" in player else 0
		if amount > 0:
			lbl_amount.text = "+" + str(amount)
			lbl_amount.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
		else:
			lbl_amount.text = "+0"
			lbl_amount.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	
	# Combat Stats
	if lbl_enemies_killed:
		lbl_enemies_killed.text = _format_number(enemies_killed)
	
	if lbl_containers_smashed:
		lbl_containers_smashed.text = _format_number(containers_smashed)
	
	if lbl_coins_collected:
		lbl_coins_collected.text = _format_number(coins_collected)
	
	if lbl_damage_dealt:
		lbl_damage_dealt.text = _format_number(total_damage_dealt)
	
	# Weapon Damage Breakdown
	_update_weapon_damage_list()

func _update_weapon_damage_list() -> void:
	if not weapon_damage_list:
		return
	
	# Clear existing entries
	for child in weapon_damage_list.get_children():
		child.queue_free()
	
	# Sort weapons by damage (highest first)
	var sorted_weapons = weapon_damage.keys()
	sorted_weapons.sort_custom(func(a, b): return weapon_damage[a] > weapon_damage[b])
	
	# Add weapon entries
	for weapon_name in sorted_weapons:
		if weapon_damage[weapon_name] <= 0:
			continue
		
		var hbox = HBoxContainer.new()
		hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var name_label = Label.new()
		name_label.text = weapon_name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 16)
		name_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
		
		var damage_label = Label.new()
		damage_label.text = _format_number(weapon_damage[weapon_name])
		damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		damage_label.add_theme_font_size_override("font_size", 16)
		damage_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
		
		hbox.add_child(name_label)
		hbox.add_child(damage_label)
		weapon_damage_list.add_child(hbox)

func _format_number(num: int) -> String:
	if num >= 1000000:
		return str(int(num / 1000000)) + "." + str(int((num % 1000000) / 100000)) + "M"
	elif num >= 1000:
		return str(int(num / 1000)) + "." + str(int((num % 1000) / 100)) + "K"
	return str(num)

func _get_player() -> Node:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0]
	return null

func _on_resume_pressed() -> void:
	resume_requested.emit()

func _on_quit_pressed() -> void:
	quit_requested.emit()

# Static methods to track stats from anywhere
static func add_enemy_kill() -> void:
	enemies_killed += 1

static func add_container_smash() -> void:
	containers_smashed += 1

static func add_coins(amount: int) -> void:
	coins_collected += amount

static func add_damage(weapon_name: String, damage: int) -> void:
	total_damage_dealt += damage
	if not weapon_damage.has(weapon_name):
		weapon_damage[weapon_name] = 0
	weapon_damage[weapon_name] += damage

static func reset_stats() -> void:
	enemies_killed = 0
	containers_smashed = 0
	coins_collected = 0
	total_damage_dealt = 0
	weapon_damage.clear()

# Instance accessors (useful when this script is autoloaded as /root/PauseMenu)
func get_total_damage_dealt() -> int:
	return total_damage_dealt

func get_weapon_damage() -> Dictionary:
	# Return a shallow copy so callers don't accidentally mutate the shared dict.
	return weapon_damage.duplicate(true)
