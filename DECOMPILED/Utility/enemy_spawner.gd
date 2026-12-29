extends Node2D

const EnemyMovement = preload("res://Utility/enemy_movement.gd")
const SpecialWaveEvent = preload("res://Utility/special_wave_event.gd")

@export var spawns: Array[Resource] = []

const DEBUG_SPAWN: = false

# ─── Tuning constants ────────────────────────────────────────────────────────
const SPAWN_MULTIPLIER: = 1.0
const SPAWN_DELAY_DIVISOR: = 1.1
const EARLY_ENEMY_UNLOCK: = true
const AGGRESSIVE_SPECIAL_EVENTS: = false
const XP_DIMINISHING_RETURNS: = true
const SPAWN_PROTECTION_TIME: = 0.8

# Minimum enemies always kept on screen — prevents empty-screen downtime
# Starts low (4) and grows to 10.
const BASE_MIN_ENEMIES: int = 4
# Maximum enemies allowed before new spawns are suppressed (performance cap)
# Starts at 35 and grows to 80.
const BASE_MAX_ENEMIES: int = 35
const PEAK_MAX_ENEMIES: int = 80

# Mini-boss gates — seconds at which a tier 14-17 mini-boss is inserted
const MINIBOSS_TIMES: Array = [300, 600, 900, 1080]

var time = 0
var time_end = 1200
var enemy_array = []
var boss_spawned = false
var _last_special_event_time: int = -120
var _miniboss_spawned: Dictionary = {}  # tracks which MINIBOSS_TIMES have fired

var boss_resource_paths = [
    "res://Enemy/death18.tscn", 
    "res://Enemy/glam18.tscn", 
    "res://Enemy/folk18.tscn", 
    "res://Enemy/prog18.tscn", 
    "res://Enemy/indus18.tscn", 
    "res://Enemy/nu18.tscn", 
    "res://Enemy/doom18.tscn", 
    "res://Enemy/black18.tscn", 
    "res://Enemy/enemy18.tscn", 
    "res://Enemy/power18.tscn",
    "res://Enemy/viking18.tscn",
    "res://Enemy/punk18.tscn"

]

@onready var timer: Timer = $Timer
@onready var player = get_tree().get_first_node_in_group("player")


var _all_enemy_scenes: Array[PackedScene] = []
var _detected_genre: int = -1

signal changetime(time)
var plus_tour := false
var tier := 0
var opener := false
var arena
var legends

func bind_difficulty():
    var wallet = get_node_or_null("/root/Global")
    if not wallet or not player:
        return
    var run = wallet.career.data.run
    plus_tour=wallet.career.plus and wallet.career.mode=="" and not run.get("free_play",false)
    tier = int(run.get("tier",0))
    opener = tier==0 and not run.get('free_play',false) and run.get('stage','') in ['level3','level6','level12'] and run.stage not in wallet.career.data.tour
    if tier in [1,2] and run.stage in wallet.career.STAGES:
        arena = preload("res://Career/hazards.gd").new()
        add_child(arena)
        arena.setup(player,run.stage,tier)

func _ready() -> void :

    add_to_group("enemy_spawner")

    if spawns.size() == 0:
        push_error("Spawns array is empty! Please populate in the inspector.")


    child_entered_tree.connect(_remember_enemy)
    _cache_enemy_scenes()

    if player:
        connect("changetime", Callable(player, "change_time"))
    else:
        push_warning("Player node not found in 'player' group.")
    bind_difficulty()
    legends=preload("res://Career/legends.gd").mount(self,player,get_node("/root/Global").selected_character)
    preload("res://World/tour_floor.gd").pilot(get_parent())
    timer.start()

    if DEBUG_SPAWN:
        print("[SPAWNER] Initialized with ", _all_enemy_scenes.size(), " enemy types, genre: ", _detected_genre)

func _cache_enemy_scenes() -> void :
    for spawn in spawns:
        var scene = spawn.get("enemy") as PackedScene
        if scene and scene.resource_path not in boss_resource_paths:
            if scene not in _all_enemy_scenes:
                _all_enemy_scenes.append(scene)


    if _all_enemy_scenes.size() > 0:
        _detected_genre = SpecialWaveEvent.detect_genre(_all_enemy_scenes)

func _physics_process(_delta: float) -> void :
    if time >= time_end:
        timer.stop()

func _on_timer_timeout() -> void :


    if boss_spawned:
        return


    time += 1
    if legends: legends.tick(time)
    if arena:
        arena.clock = time
    emit_signal("changetime", time)

    if time <= time_end and spawns.size() > 0:


        if time == 1180 and not boss_spawned:
            for spawn in spawns:
                var enemy_scene = spawn.get("enemy") as PackedScene
                if enemy_scene and enemy_scene.resource_path in boss_resource_paths:
                    var boss = enemy_scene.instantiate()
                    if tier>0 and enemy_scene.resource_path.ends_with("/punk18.tscn"):
                        boss.hp = maxi(boss.hp,500)
                    apply_enemy_scaling(boss, time)
                    enemy_array.append(boss)
                    add_child(boss)
                    boss.global_position = _safe_spawn(boss,get_random_position())

                    if boss.has_signal("boss_defeated"):
                        boss.boss_defeated.connect(player._on_boss_defeated)
                        if DEBUG_SPAWN:
                            print("Connected boss_defeated signal for boss:", enemy_scene.resource_path)

                    if arena:
                        arena.encounter(boss,true)
                    boss_spawned = true
                    if legends: legends.boss(4)
                    if DEBUG_SPAWN:
                        print("Boss spawned:", enemy_scene.resource_path, "at time:", time)



                    return




        # Resolve gates before special waves can return early.
        for gate in MINIBOSS_TIMES:
            if time == gate and not _miniboss_spawned.has(gate) and not boss_spawned:
                _spawn_miniboss(gate)
                _miniboss_spawned[gate] = true

        var event_chance_mult: float = 3.0 if AGGRESSIVE_SPECIAL_EVENTS else 1.0
        if _should_trigger_special_event(event_chance_mult):
            _spawn_special_event()
            _last_special_event_time = time
            return




        # Reserve capacity across the entire batch, including dynamic enemies.
        var current_max := _normal_limit()
        var active_count := get_tree().get_node_count_in_group("enemy")
        if active_count >= current_max:
            return
        if EARLY_ENEMY_UNLOCK and time % 3 == 0:
            _spawn_from_dynamic_pool()
            active_count = get_tree().get_node_count_in_group("enemy")

        # ── Minimum-enemy floor: refill when screen feels empty ───────────────
        var current_min: int = BASE_MIN_ENEMIES + clampi(int(float(time) / 120.0), 0, 6)
        if active_count < current_min and not boss_spawned and _all_enemy_scenes.size() > 0:
            var deficit: int = current_min - active_count
            var fill_scene: PackedScene = _all_enemy_scenes[randi() % _all_enemy_scenes.size()]
            for _i in range(mini(mini(deficit, 4), current_max - active_count)):  # spawn at most 4 per tick to avoid stutters
                var fill_enemy = fill_scene.instantiate()
                apply_enemy_scaling(fill_enemy, time)
                _assign_movement_pattern(fill_enemy, time)
                enemy_array.append(fill_enemy)
                add_child(fill_enemy)
                active_count += 1
                fill_enemy.global_position = _safe_spawn(fill_enemy,get_random_position())

        for spawn in spawns:
            if spawn is Resource:
                var time_start = spawn.get("time_start") as int
                var time_end_spawn = spawn.get("time_end") as int
                var base_enemy_num: int = spawn.get("enemy_num") as int
                var base_spawn_delay: float = spawn.get("enemy_spawn_delay") as float
                var enemy_scene = spawn.get("enemy") as PackedScene
                var spawn_delay_counter = spawn.get("spawn_delay_counter") as int


                var enemy_num: int = int(ceil(float(base_enemy_num) * SPAWN_MULTIPLIER))
                var enemy_spawn_delay: float = maxf(base_spawn_delay / SPAWN_DELAY_DIVISOR, 1.0)


                if enemy_scene and enemy_scene.resource_path in boss_resource_paths:
                    continue

                if enemy_scene and time >= time_start and time <= time_end_spawn:
                    if spawn_delay_counter < enemy_spawn_delay:
                        spawn.set("spawn_delay_counter", spawn_delay_counter + 1)
                    else:
                        spawn.set("spawn_delay_counter", 0)
                        var counter = 0
                        while counter < enemy_num and active_count < current_max:
                            active_count += 1
                            var enemy = enemy_scene.instantiate()
                            apply_enemy_scaling(enemy, time)

                            _assign_movement_pattern(enemy, time)
                            enemy_array.append(enemy)
                            add_child(enemy)
                            enemy.global_position = _safe_spawn(enemy,get_random_position())
                            if DEBUG_SPAWN and counter == 0:
                                print("[SPAWN] ", enemy_scene.resource_path.get_file(), " x", enemy_num, " pattern:", enemy.movement_pattern, " @t=", time)
                            counter += 1

func _should_trigger_special_event(chance_multiplier: float) -> bool:

    if time - _last_special_event_time < 45:
        return false


    if time % 120 == 0 and time > 0:
        return true


    var chance: float = (0.01 + (float(time) / 1200.0) * 0.02) * chance_multiplier
    return randf() < chance

func _normal_limit() -> int:
    return int(lerpf(float(BASE_MAX_ENEMIES), float(PEAK_MAX_ENEMIES), clampf(float(time) / 1200.0, 0.0, 1.0)))

func _spawn_from_dynamic_pool() -> void :
    var slots := _normal_limit() - get_tree().get_node_count_in_group("enemy")
    if slots <= 0:
        return
    if _all_enemy_scenes.is_empty() or not player:
        return



    var unlock_ratio: float = 0.3 + (float(time) / 1200.0) * 0.7
    var unlocked_count: int = maxi(1, int(float(_all_enemy_scenes.size()) * unlock_ratio))


    var scene_index: int = randi() % unlocked_count
    var scene: PackedScene = _all_enemy_scenes[scene_index]


    var spawn_count: int = 1 + randi() % 3
    for i in range(mini(slots, spawn_count)):
        var enemy = scene.instantiate()
        apply_enemy_scaling(enemy, time)
        _assign_movement_pattern(enemy, time)
        enemy_array.append(enemy)
        add_child(enemy)
        enemy.global_position = _safe_spawn(enemy,get_random_position())

    if DEBUG_SPAWN:
        print("[DYNAMIC] ", scene.resource_path.get_file(), " x", spawn_count, " (unlocked ", unlocked_count, "/", _all_enemy_scenes.size(), ") @t=", time)

func _spawn_special_event() -> void :
    if not player or _all_enemy_scenes.is_empty():
        return

    var viewport_size: Vector2 = get_viewport_rect().size


    var genre: SpecialWaveEvent.MetalGenre = _detected_genre as SpecialWaveEvent.MetalGenre
    var event_type: SpecialWaveEvent.EventType = SpecialWaveEvent.get_event_type(time, genre)


    var scenes_array: Array = []
    for s in _all_enemy_scenes:
        scenes_array.append(s)

    var spawn_data: Array[Dictionary] = SpecialWaveEvent.execute_event(
        event_type, player.global_position, scenes_array, time, viewport_size
    )

    # Allow special formations some headroom. Boss gates run before this.
    var remaining := PEAK_MAX_ENEMIES + 16 - get_tree().get_node_count_in_group("enemy")
    for data in spawn_data:
        if remaining <= 0:
            break
        var scene: PackedScene = data.get("scene") as PackedScene
        if scene == null:
            continue

        remaining -= 1
        var enemy = scene.instantiate()
        apply_enemy_scaling(enemy, time)


        var hp_mult: float = data.get("hp_mult") if data.has("hp_mult") else 1.0
        var speed_mult: float = data.get("speed_mult") if data.has("speed_mult") else 1.0
        var damage_mult: float = data.get("damage_mult") if data.has("damage_mult") else 1.0
        var exp_mult: float = data.get("exp_mult") if data.has("exp_mult") else 1.0
        var scale_mult: float = data.get("scale_mult") if data.has("scale_mult") else 1.0

        enemy.hp = int(float(enemy.hp) * hp_mult)
        enemy.movement_speed = enemy.movement_speed * speed_mult
        enemy.enemy_damage = int(float(enemy.enemy_damage) * damage_mult)
        enemy.experience = int(float(enemy.experience) * exp_mult)


        var pattern: int = data.get("pattern") if data.has("pattern") else 0
        enemy.movement_pattern = pattern
        enemy._pattern_speed_mult = 1.0


        if scale_mult != 1.0 and enemy.has_node("Sprite2D"):
            enemy.get_node("Sprite2D").scale *= scale_mult

        enemy_array.append(enemy)
        add_child(enemy)
        var pos = data.get("position")
        enemy.global_position = _safe_spawn(enemy,pos if pos != null else get_random_position())

    if DEBUG_SPAWN:
        print("[SPECIAL EVENT] Genre:", genre, " Type:", event_type, " spawned:", spawn_data.size(), " enemies @t=", time)


var _current_pack_pattern: int = -1
var _pack_enemies_remaining: int = 0
const PACK_SIZE_MIN: int = 4
const PACK_SIZE_MAX: int = 8

func _assign_movement_pattern(enemy: Node, current_time: int) -> void :




    if _pack_enemies_remaining > 0:
        enemy.movement_pattern = _current_pack_pattern
        _pack_enemies_remaining -= 1
        return


    var pack_chance: float = 0.25 + (float(current_time) / 1200.0) * 0.35
    if randf() < pack_chance:

        _current_pack_pattern = EnemyMovement.get_random_pattern(current_time)
        _pack_enemies_remaining = randi_range(PACK_SIZE_MIN, PACK_SIZE_MAX) - 1
        enemy.movement_pattern = _current_pack_pattern
        if DEBUG_SPAWN:
            print("[PACK] Starting pack of ", _pack_enemies_remaining + 1, " ", EnemyMovement.Pattern.keys()[_current_pack_pattern], " enemies")
        return


    var pattern_chance: float = 0.4 + (float(current_time) / 1200.0) * 0.3
    if randf() < pattern_chance:
        enemy.movement_pattern = EnemyMovement.get_random_pattern(current_time)
    else:
        enemy.movement_pattern = EnemyMovement.Pattern.DIRECT

func apply_enemy_scaling(enemy: Node, current_time: int) -> void :






    # HP: soften power curve (1.5 instead of 2.0)
    var hp_scale: float = 1.0 + pow(float(current_time) / 450.0, 1.5) * 3.0

    # Damage: gentler ramp
    var damage_scale: float = 1.0 + (float(current_time) / 1200.0) * 3.0

    # Speed: Significant reduction to keep enemies kitable.
    # Starts at 1.1x and scales more slowly.
    var speed_scale: float = 1.1 + (float(current_time) / 1200.0) * 1.5
    # Floor: ensure movement_speed never goes below 28 after scaling
    var new_speed: float = enemy.movement_speed * speed_scale
    enemy.movement_speed = maxf(new_speed, 28.0)

    # XP Drop Chance: Reduce screen clutter early game.
    # Starts at 35% chance, grows to 85% at 20 min.
    var drop_chance: float = clampf(0.35 + (float(current_time) / 1200.0) * 0.50, 0.35, 1.0)
    if " _drop_xp_chance" in enemy or enemy.get("_drop_xp_chance") != null:
         enemy.set("_drop_xp_chance", drop_chance)
    elif enemy.has_method("set"):
         enemy.set("_drop_xp_chance", drop_chance)

    # XP Scale: Keep the base scaling but it will be combined with the drop chance compensation in enemy.gd
    var xp_scale: float = 0.5 + (float(current_time) / 1200.0) * 0.5

    if tier>0:
        hp_scale *= 1.18 if tier==1 else 1.38
        damage_scale *= 1.08 if tier==1 else 1.16
        enemy.movement_speed *= 1.04 if tier==1 else 1.08
    if plus_tour:
        hp_scale *= 1.30
        damage_scale *= 1.15
        enemy.movement_speed *= 1.06
    if opener and not plus_tour and current_time<300:
        var ease := lerpf(0.8,1.0,current_time/300.0)
        hp_scale *= ease
        damage_scale *= ease
    enemy.hp           = maxi(1,int(float(enemy.hp) * hp_scale))
    enemy.enemy_damage = maxi(1,int(float(enemy.enemy_damage) * damage_scale)) if enemy.enemy_damage>0 else 0
    enemy.experience   = maxi(1, int(float(enemy.experience) * xp_scale))

    if SPAWN_PROTECTION_TIME > 0.0 and enemy.has_method("grant_spawn_protection"):
        enemy.grant_spawn_protection(SPAWN_PROTECTION_TIME)

    if current_time >= 1180 and enemy.is_in_group("enemy"):
        enemy.hp           = int(float(enemy.hp) * 1.5)
        enemy.enemy_damage = int(float(enemy.enemy_damage) * 1.3)
        enemy.experience   = int(float(enemy.experience) * 1.2)  # only slight bonus at boss

func get_random_position():
    var vpr = get_viewport_rect().size * randf_range(1.1, 1.4)
    var top_left = Vector2(player.global_position.x - vpr.x / 2.0, player.global_position.y - vpr.y / 2.0)
    var top_right = Vector2(player.global_position.x + vpr.x / 2.0, player.global_position.y - vpr.y / 2.0)
    var bottom_left = Vector2(player.global_position.x - vpr.x / 2.0, player.global_position.y + vpr.y / 2.0)
    var bottom_right = Vector2(player.global_position.x + vpr.x / 2.0, player.global_position.y + vpr.y / 2.0)
    var side = ["up", "down", "right", "left"].pick_random()
    var a = Vector2()
    var b = Vector2()

    match side:
        "up":
            a = top_left;b = top_right
        "down":
            a = bottom_left;b = bottom_right
        "right":
            a = top_right;b = bottom_right
        "left":
            a = top_left;b = bottom_left

    return Vector2(
        randf_range(a.x, b.x), 
        randf_range(a.y, b.y)
    )

func _on_enemy_remove_from_array(object: Node) -> void:
    enemy_array.erase(object)

# ─── Five-minute mini-boss spawner ───────────────────────────────────────────
# Picks a tier 14-17 enemy matching the level genre, enlarges it, tints it
# blood-red, and grants it heavily boosted HP/damage. No new scenes required.
func _spawn_miniboss(gate_time: int) -> void:
    if not player or _all_enemy_scenes.is_empty():
        return

    # Build a pool of tier 14-17 scenes for this genre
    var tier_pool: Array[PackedScene] = []
    var genre_keywords: Array = []
    match _detected_genre:
        0:  genre_keywords = ["death"]    # DEATH
        1:  genre_keywords = ["black"]    # BLACK
        2:  genre_keywords = ["enemy"]    # THRASH
        3:  genre_keywords = ["doom"]     # DOOM
        4:  genre_keywords = ["power"]    # POWER
        5:  genre_keywords = ["viking"]   # VIKING
        6:  genre_keywords = ["folk"]     # FOLK
        7:  genre_keywords = ["prog"]     # PROG
        8:  genre_keywords = ["indus"]    # INDUS
        9:  genre_keywords = ["glam"]     # GLAM
        10: genre_keywords = ["nu"]       # NU
        _:  genre_keywords = []          # GENERIC — use any

    for scene in _all_enemy_scenes:
        if not scene is PackedScene:
            continue
        var path: String = scene.resource_path.to_lower()
        # Must be tier 14-17 (scene name ends with 14-17)
        var is_right_tier: bool = false
        for t in ["14", "15", "16", "17"]:
            if path.ends_with(t + ".tscn"):
                is_right_tier = true
                break
        if not is_right_tier:
            continue
        # Genre match (or accept any when GENERIC)
        if genre_keywords.is_empty():
            tier_pool.append(scene)
        else:
            for kw in genre_keywords:
                if kw in path:
                    tier_pool.append(scene)
                    break

    # Fall back to any scene if genre pool is empty
    if tier_pool.is_empty():
        tier_pool.assign(_all_enemy_scenes)

    var chosen_scene: PackedScene = tier_pool[randi() % tier_pool.size()]

    # Spawn position just off-screen
    var angle: float = randf() * TAU
    var spawn_dist: float = get_viewport_rect().size.length() * 0.55
    var mb_pos: Vector2 = player.global_position + Vector2(cos(angle), sin(angle)) * spawn_dist

    # Scale HP with gate index (later gates are harder)
    var gate_index: int = MINIBOSS_TIMES.find(gate_time)
    var hp_mult: float = 12.0 + float(gate_index) * 6.0   # 12x, 18x, 24x
    var dmg_mult: float = 3.0 + float(gate_index) * 0.5

    var mb = chosen_scene.instantiate()
    apply_enemy_scaling(mb, time)
    mb.hp           = int(float(mb.hp) * hp_mult)
    mb.enemy_damage = int(float(mb.enemy_damage) * dmg_mult)
    mb.movement_speed *= 0.75      # Slower so it feels heavy and deliberate
    mb.experience   = int(float(mb.experience) * 5.0)
    mb.movement_pattern = EnemyMovement.Pattern.CHARGE

    # Enlarge sprite to make it unmistakably a mini-boss
    if mb.has_node("Sprite2D"):
        mb.get_node("Sprite2D").scale *= 2.5

    enemy_array.append(mb)
    mb.set_meta("case_gate",gate_time)
    add_child(mb)
    mb.global_position = _safe_spawn(mb,mb_pos)
    if legends and gate_index>=0: legends.boss(gate_index)
    if arena:
        arena.encounter(mb,false)

    # Blood-red pulsing tint
    mb.call_deferred("_apply_miniboss_tint")

    # ── Health bar: reuse the boss health widget ──────────────────────────────
    var HealthWidget: PackedScene = preload("res://Utility/boss_health_widget.tscn")
    var widget: Node = HealthWidget.instantiate()
    # Add it as a sibling of the mini-boss (in the spawner's parent) so it can
    # use top_level = true and follow the mini-boss world position correctly.
    call_deferred("_attach_miniboss_widget", widget, mb, gate_index)

    # Real kills only. Scene teardown and despawns award nothing.
    mb.remove_from_array.connect(_drop_case, CONNECT_ONE_SHOT)

    # Spawn a small escort to keep pressure on while the mini-boss is alive
    var escort_count: int = 4
    for i in range(escort_count):
        var e_angle: float = angle + (float(i) / float(escort_count)) * TAU
        var e_pos: Vector2 = mb_pos + Vector2(cos(e_angle), sin(e_angle)) * 120.0
        var escort = chosen_scene.instantiate()
        apply_enemy_scaling(escort, time)
        escort.movement_pattern = EnemyMovement.Pattern.FLANKING
        enemy_array.append(escort)
        add_child(escort)
        escort.global_position = _safe_spawn(escort,e_pos)

func _drop_case(dead: Node2D) -> void:
    if not is_instance_valid(player) or not dead.has_meta("case_gate"):
        return
    get_node("/root/Global").career.miniboss(int(dead.get_meta("case_gate")))
    player.cases.call_deferred("drop",dead.global_position)

func _attach_miniboss_widget(widget: Node, mb: Node, gate_index: int) -> void:
    if not is_instance_valid(mb) or not is_instance_valid(widget):
        return
    # Add to the level root so it can go top_level
    var level_root: Node = get_parent()
    if level_root == null:
        level_root = get_tree().get_root()
    level_root.add_child(widget)
    # Give it a name that reflects which gate this is
    var gate_names: Array = ["MINI-BOSS", "ELITE", "CHAMPION", "HEADLINER"]
    if widget.has_node("Name"):
        var lbl: Label = widget.get_node("Name")
        lbl.text = gate_names[clampi(gate_index, 0, 3)]
    # Attach tracking
    if widget.has_method("attach_to_boss"):
        widget.call("attach_to_boss", mb)

func _remember_enemy(node:Node):
    if node.scene_file_path.begins_with("res://Enemy/"):
        get_node("/root/Global").career.encounter(node)

func _safe_spawn(e,at):
    if is_instance_valid(player) and player.has_meta("pit"):
        return player.get_meta("pit").spawn_at(e,at)
    return at
