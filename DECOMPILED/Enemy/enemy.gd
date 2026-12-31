extends CharacterBody2D

var pit=null
var route_state={}
const WALL_LAYER: = 16
const BossHealthWidgetScene: PackedScene = preload("res://Utility/boss_health_widget.tscn")
const EnemyMovement = preload("res://Utility/enemy_movement.gd")
const FlankerProjectileScene: PackedScene = preload("res://Enemy/flanker_projectile.tscn")

@export var movement_speed = 20.0
@export var hp = 10
@export var knockback_recovery = 3.5
@export var experience = 1
@export var enemy_damage = 1
@export var default_facing_right = true


var movement_pattern: int = 0
var _movement_state: Dictionary = {}
var _pattern_speed_mult: float = 1.0
var _drop_xp_chance: float = 1.0


var _flanker_volley_cooldown: float = 0.0
var _flanker_volleys_fired: int = 0
const FLANKER_VOLLEY_PAUSE: float = 3.0
const FLANKER_MAX_VOLLEYS: int = 3


var _spawn_protection_timer: float = 0.0
var _damage_reduction: float = 0.0

var knockback = Vector2.ZERO
var _status_effects = {}

@onready var player = get_tree().get_first_node_in_group("player")
@onready var loot_base = get_tree().get_first_node_in_group("loot")
@onready var sprite = $Sprite2D
@onready var anim = $AnimationPlayer
@onready var snd_hit = $snd_hit
@onready var hitBox = $HitBox

var death_anim = preload("res://Enemy/explosion.tscn")
const SoulDrops = preload("res://Objects/experience_gem.gd")
var exp_gem = preload("res://Objects/experience_gem.tscn")

var _is_charmed: bool = false
var _original_damage: int
var _original_speed: float

signal remove_from_array(object)
signal boss_defeated

var boss_resource_paths = [
    "res://Enemy/death18.tscn", 
    "res://Enemy/black18.tscn", 
    "res://Enemy/enemy18.tscn", 
    "res://Enemy/doom18.tscn", 
    "res://Enemy/glam18.tscn", 
    "res://Enemy/folk18.tscn", 
    "res://Enemy/prog18.tscn", 
    "res://Enemy/indus18.tscn", 
    "res://Enemy/nu18.tscn", 
        "res://Enemy/power18.tscn", 
        "res://Enemy/viking18.tscn", 
        "res://Enemy/punk18.tscn"
]




func _ready() -> void :
    add_to_group("enemy")

    if scene_file_path in boss_resource_paths and BossHealthWidgetScene != null:
        var widget: = BossHealthWidgetScene.instantiate() as Node2D
        if widget and get_parent():
            get_parent().add_child(widget)
            widget.call_deferred("attach_to_boss", self)

    # Check animation resources once per loaded walk cycle and sheet size.
    var frames = sprite.hframes * sprite.vframes
    var walk = anim.get_animation("walk") if anim.has_animation("walk") else null
    if walk and walk.get_meta("checked_sheet", -1) != frames:
        for clip in anim.get_animation_list():
            var cycle = anim.get_animation(clip)
            for t in range(cycle.get_track_count()-1,-1,-1):
                var track_path := str(cycle.track_get_path(t))
                if not track_path.ends_with(":frame"):continue
                if anim.get_node(anim.root_node).get_node_or_null(NodePath(track_path.get_slice(":",0))) != sprite:continue
                var kind = cycle.track_get_type(t)
                if kind == Animation.TYPE_BEZIER:
                    # A sprite index must be discrete, even between valid keys.
                    var replacement = cycle.add_track(Animation.TYPE_VALUE)
                    cycle.track_set_path(replacement,cycle.track_get_path(t))
                    cycle.value_track_set_update_mode(replacement,Animation.UPDATE_DISCRETE)
                    cycle.track_set_interpolation_type(replacement,Animation.INTERPOLATION_NEAREST)
                    cycle.track_set_enabled(replacement,cycle.track_is_enabled(t))
                    for k in cycle.track_get_key_count(t):
                        var raw = roundi(cycle.bezier_track_get_key_value(t,k))
                        cycle.track_insert_key(replacement,cycle.track_get_key_time(t,k),posmod(raw,frames))
                    cycle.remove_track(t)
                elif kind == Animation.TYPE_VALUE:
                    cycle.value_track_set_update_mode(t,Animation.UPDATE_DISCRETE)
                    for k in cycle.track_get_key_count(t):
                        var raw = int(cycle.track_get_key_value(t,k))
                        if raw < 0 or raw >= frames:
                            cycle.track_set_key_value(t,k,posmod(raw,frames))
        walk.set_meta("checked_sheet", frames)
    anim.play("walk")
    hitBox.damage = enemy_damage

    collision_mask |= WALL_LAYER
    if player and player.has_meta("pit"): pit=player.get_meta("pit")

func pull_to(point:Vector2,amount:float):
    var dest=global_position.move_toward(point,amount)
    if is_instance_valid(pit) and pit.solid:
        move_and_collide(dest-global_position)
    else:
        global_position=dest

func _physics_process(delta: float) -> void :
    # Check if frozen - skip all movement
    if _status_effects.has("freeze"):
        return

    if _spawn_protection_timer > 0.0:
        _spawn_protection_timer -= delta

        _damage_reduction = clampf(_spawn_protection_timer / 0.8, 0.0, 0.9)
    else:
        _damage_reduction = 0.0

    knockback = knockback.move_toward(Vector2.ZERO, knockback_recovery)
    var direction: Vector2 = global_position.direction_to(player.global_position)
    var speed_mult: float = 1.0

    if _is_charmed:
        var target = _find_nearest_enemy()
        if target:
            direction = global_position.direction_to(target.global_position)
        else:
            direction = Vector2.ZERO
    elif movement_pattern != 0:

        var result: Dictionary = EnemyMovement.get_movement(self, player, movement_pattern as EnemyMovement.Pattern, delta, _movement_state)
        direction = result.get("direction", direction)
        speed_mult = result.get("speed_mult", 1.0)
        _movement_state = result.get("state", _movement_state)


    if movement_pattern == EnemyMovement.Pattern.FLANKING and _flanker_volleys_fired < FLANKER_MAX_VOLLEYS:
        _flanker_volley_cooldown -= delta
        if _flanker_volley_cooldown <= 0.0:
            _fire_flanker_volley()
            _flanker_volleys_fired += 1
            _flanker_volley_cooldown = FLANKER_VOLLEY_PAUSE

    if is_instance_valid(pit) and not _is_charmed:
        direction=pit.steer(self,direction,route_state)
    velocity = direction * movement_speed * speed_mult * _pattern_speed_mult
    if has_meta("overclock_until") and player.get("soul") and player.soul.clock<get_meta("overclock_until"):velocity*=0.55
    velocity += knockback
    move_and_slide()

    if default_facing_right:
        if direction.x > 0.1:
            sprite.flip_h = false
        elif direction.x < -0.1:
            sprite.flip_h = true
    else:
        if direction.x > 0.1:
            sprite.flip_h = true
        elif direction.x < -0.1:
            sprite.flip_h = false

var _facemelt_drop: int = -1

func kill_by_facemelt(drop_xp: bool) -> void:
    if is_queued_for_deletion() or _is_charmed or scene_file_path in boss_resource_paths:
        return
    _facemelt_drop = int(drop_xp)
    _damage_reduction = 0.0
    _on_hurt_box_hurt(maxi(1, ceili(hp)), Vector2.ZERO, 0.0, "Facemelt")

func death() -> void :
    if is_queued_for_deletion():
        return
    emit_signal("remove_from_array", self)

    if is_instance_valid(player) and player.get("guitars") and not _is_charmed:
        if player.get("soul"):player.soul.slain(self)
        player.guitars.slain()

    # Track enemy kill stat (prefer static class call, fallback to instance)
    if typeof(PauseMenu) != TYPE_NIL:
        PauseMenu.add_enemy_kill()
    else:
        var pause_menu = get_tree().get_first_node_in_group("pause_menu")
        if pause_menu and pause_menu.has_method("add_enemy_kill"):
            pause_menu.call("add_enemy_kill")

    if scene_file_path in boss_resource_paths:
        emit_signal("boss_defeated")

    var enemy_death = death_anim.instantiate()
    enemy_death.scale = Vector2(1.0, 1.0)
    enemy_death.global_position = global_position
    get_parent().call_deferred("add_child", enemy_death)

    if _facemelt_drop == 1 or (_facemelt_drop < 0 and randf() <= _drop_xp_chance):
        # Compensate for drop chance to keep total expected XP consistent
        var payout: int = experience if _facemelt_drop == 1 else int(float(experience) / _drop_xp_chance)
        if _facemelt_drop<0 and is_instance_valid(player) and player.has_method("get_effective_luck") and randf()<0.25*player.get_effective_luck():
            payout+=maxi(1,ceili(payout*0.5))
        SoulDrops.deposit.call_deferred(loot_base, exp_gem, global_position, payout)

    queue_free()


func grant_spawn_protection(duration: float) -> void:
    _spawn_protection_timer = duration
    _damage_reduction = 0.9

# Called deferred by the spawner to mark this enemy as a mini-boss with a
# blood-red tint that pulses so it's unmistakable on screen.
func _apply_miniboss_tint() -> void:
    if not sprite:
        return
    # Deep crimson base with a bright-red throb
    sprite.modulate = Color(1.0, 0.15, 0.15, 1.0)
    var t := create_tween().set_loops()
    t.tween_property(sprite, "modulate", Color(1.0, 0.35, 0.35, 1.0), 0.6).set_trans(Tween.TRANS_SINE)
    t.tween_property(sprite, "modulate", Color(1.0, 0.10, 0.10, 1.0), 0.6).set_trans(Tween.TRANS_SINE)



func _fire_flanker_volley() -> void :
    if not is_instance_valid(player):
        return

    var space: int = preload("res://Utility/crowd_limit.gd").ledger(self).room(true)
    if space<2:return
    var proj_count: int = mini(space, randi_range(2, 3))
    var base_dir: Vector2 = global_position.direction_to(player.global_position)
    var spread: float = 0.25

    for i in range(proj_count):
        var proj: Node2D = preload("res://Utility/crowd_limit.gd").launch(self,FlankerProjectileScene,true) as Node2D
        if proj:

            var angle_offset: float = (float(i) - float(proj_count - 1) / 2.0) * spread
            var dir: Vector2 = base_dir.rotated(angle_offset)

            proj.global_position = global_position
            proj.setup(dir, 180.0, enemy_damage)
            get_parent().call_deferred("add_child", proj)

func _on_hurt_box_hurt(damage: int, angle: Vector2, knockback_amount: float, weapon_name: String = "unknown") -> void :
    if _is_charmed:
        return

    # Track damage dealt (prefer static class call, fallback to instance)
    if typeof(PauseMenu) != TYPE_NIL:
        PauseMenu.add_damage(weapon_name, damage)
    else:
        var pause_menu = get_tree().get_first_node_in_group("pause_menu")
        if pause_menu and pause_menu.has_method("add_damage"):
            pause_menu.call("add_damage", weapon_name, damage)

    var actual_damage: int = damage
    if _damage_reduction > 0.0:
        actual_damage = maxi(1, int(float(damage) * (1.0 - _damage_reduction)))

    hp -= actual_damage
    knockback = angle * knockback_amount
    if hp <= 0:
        death()
    else:
        snd_hit.play()
        _flash_tint(Color(1, 0.25, 0.25, 1.0), 0.15)

func _apply_status_effect(effect_name: String, duration: float, params: Dictionary) -> void :
    if effect_name == "charm" and (has_meta("case_gate") or scene_file_path in boss_resource_paths):
        return


    if not _status_effects.has(effect_name):


        _status_effects[effect_name] = {"duration_timer": null, "tick_timer": null, "params": params, "applied_at": 0}
    else:
        _status_effects[effect_name]["params"] = params
        _status_effects[effect_name]["applied_at"] = 0


    var dur_timer: Timer = _status_effects[effect_name]["duration_timer"]
    if dur_timer:
        dur_timer.stop()
    else:
        dur_timer = Timer.new()
        add_child(dur_timer)
        _status_effects[effect_name]["duration_timer"] = dur_timer

    dur_timer.wait_time = duration
    dur_timer.one_shot = true
    var expired_callable = Callable(self, "_on_status_expired").bind(effect_name)
    if not dur_timer.is_connected("timeout", expired_callable):
        dur_timer.timeout.connect(expired_callable)
    dur_timer.start()


    match effect_name:
        "poison":

            var tick_int = params.get("tick_interval", 0.5)
            var _dmg = params.get("damage", 1)
            var t = _status_effects[effect_name]["tick_timer"]
            if t:
                t.stop()
            else:
                t = Timer.new()
                add_child(t)
                _status_effects[effect_name]["tick_timer"] = t
            t.wait_time = tick_int
            t.one_shot = false
            var tick_callable = Callable(self, "_on_status_tick").bind(effect_name)
            if not t.is_connected("timeout", tick_callable):
                t.timeout.connect(tick_callable)
            t.start()

            sprite.modulate = Color(0.6, 1.0, 0.6, 1.0)
        "burn":
            var tick_int_b = params.get("tick_interval", 0.5)
            var _dmg_b = params.get("damage", 1)
            var tb = _status_effects[effect_name]["tick_timer"]
            if tb:
                tb.stop()
            else:
                tb = Timer.new()
                add_child(tb)
                _status_effects[effect_name]["tick_timer"] = tb
            tb.wait_time = tick_int_b
            tb.one_shot = false
            var tick_callable_b = Callable(self, "_on_status_tick").bind(effect_name)
            if not tb.is_connected("timeout", tick_callable_b):
                tb.timeout.connect(tick_callable_b)
            tb.start()
            sprite.modulate = Color(1.0, 0.5, 0.5, 1.0)
        "slow":

            var slow_factor = params.get("slow_factor", 0.5)

            if not _status_effects[effect_name].has("original_speed"):
                _status_effects[effect_name]["original_speed"] = movement_speed
            movement_speed = float(movement_speed) * float(slow_factor)
            sprite.modulate = Color(0.6, 0.6, 1.0, 1.0)
        "charm":
            _is_charmed = true
            _original_damage = enemy_damage
            _original_speed = movement_speed
            enemy_damage = _original_damage
            movement_speed = _original_speed * 0.9
            sprite.modulate = Color(1.0, 0.6, 0.8, 1.0)
            if hitBox:
                hitBox.monitoring = false
            var t_charm = _status_effects[effect_name]["tick_timer"]
            if t_charm:
                t_charm.stop()
            else:
                t_charm = Timer.new()
                add_child(t_charm)
                _status_effects[effect_name]["tick_timer"] = t_charm
            t_charm.wait_time = 0.6
            t_charm.one_shot = false
            var tick_callable_c = Callable(self, "_on_status_tick").bind(effect_name)
            if not t_charm.is_connected("timeout", tick_callable_c):
                t_charm.timeout.connect(tick_callable_c)
            t_charm.start()
        "freeze":
            # Freeze effect - enemy stops moving, turns dark blue with haze
            sprite.modulate = Color(0.3, 0.5, 0.8, 0.7)
            if anim:
                anim.pause()

func _flash_tint(color: Color, duration: float) -> void :
    if not sprite:
        return
    var t: = create_tween()
    t.tween_property(sprite, "modulate", color, duration * 0.5)
    t.tween_property(sprite, "modulate", Color.WHITE, duration * 0.5)

func _on_status_tick(effect_name: String) -> void :
    if not _status_effects.has(effect_name):
        return
    var params = _status_effects[effect_name]["params"]
    var dmg = int(params.get("damage", 1))
    if effect_name == "charm":
        var target = _find_nearest_enemy()
        if target and target.has_method("_on_hurt_box_hurt"):
            var dir = (target.global_position - global_position).normalized()
            target._on_hurt_box_hurt(dmg, dir, 0)
    else:

        _on_hurt_box_hurt(dmg, Vector2.ZERO, 0)

func _on_status_expired(effect_name: String) -> void :
    if not _status_effects.has(effect_name):
        return

    var entry = _status_effects[effect_name]
    if entry["duration_timer"]:
        entry["duration_timer"].stop()
        entry["duration_timer"].queue_free()
    if entry["tick_timer"]:
        entry["tick_timer"].stop()
        entry["tick_timer"].queue_free()


    if effect_name == "slow" and entry.has("original_speed"):
        movement_speed = entry["original_speed"]
    elif effect_name == "charm":
        _is_charmed = false
        movement_speed = _original_speed if _original_speed else movement_speed
        enemy_damage = _original_damage if _original_damage else enemy_damage
        if hitBox:
            hitBox.monitoring = true
    elif effect_name == "freeze":
        # Resume animation when unfrozen
        if anim and sprite.hframes * sprite.vframes > 1 and not anim.assigned_animation.is_empty():
            anim.play()


    _status_effects.erase(effect_name)


    if _status_effects.size() > 0:
        var last = null
        for k in _status_effects.keys():
            last = k

        if last == "poison":
            sprite.modulate = Color(0.6, 1.0, 0.6, 1.0)
        elif last == "burn":
            sprite.modulate = Color(1.0, 0.5, 0.5, 1.0)
        elif last == "slow":
            sprite.modulate = Color(0.6, 0.6, 1.0, 1.0)
        elif last == "freeze":
            sprite.modulate = Color(0.3, 0.5, 0.8, 0.7)
    else:
        sprite.modulate = Color(1, 1, 1, 1)

var _cached_nearest_enemy = null
var _nearest_enemy_cache_time: float = 0.0
const NEAREST_ENEMY_CACHE_INTERVAL: float = 0.2

func _find_nearest_enemy():

    var current_time = Time.get_ticks_msec() / 1000.0
    if _cached_nearest_enemy != null and is_instance_valid(_cached_nearest_enemy) and (current_time - _nearest_enemy_cache_time) < NEAREST_ENEMY_CACHE_INTERVAL:
        return _cached_nearest_enemy

    var best = null
    var best_dist = INF
    for n in get_tree().get_nodes_in_group("enemy"):
        if n == self:
            continue
        if not is_instance_valid(n):
            continue

        if "_is_charmed" in n and n._is_charmed:
            continue
        var d = global_position.distance_squared_to(n.global_position)
        if d < best_dist:
            best_dist = d
            best = n

    _cached_nearest_enemy = best
    _nearest_enemy_cache_time = current_time
    return best
