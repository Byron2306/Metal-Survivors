extends RefCounted

const BOOK = preload("res://Ascension/catalog.gd")
const DB = preload("res://Utility/upgrade_db.gd")
const STATS = {
    "armor":"armor", "speed":"movement_speed", "ring":"additional_attacks",
    "tome":"spell_size", "scroll":"spell_cooldown", "iron_will":"maxhp",
    "power_chord":"damage_multiplier", "shred_drive":"projectile_speed_multiplier",
    "resonance_pedal":"effect_duration_multiplier", "stage_magnet":"pickup_radius_bonus",
    "blood_oath":"hp_regen_per_sec", "xp_booster":"xp_multiplier"
}
var initial := {}

# Capture only the fields owned by this item, before its first ordinary or debug rank.
func remember(hero, base: String) -> void:
    if initial.has(base) or not DB.UPGRADES.has(base+"1"):
        return
    var snapshot := {}
    if STATS.has(base):
        snapshot[STATS[base]] = hero.get(STATS[base])
    else:
        var key: String = BOOK.KEYS.get(base, base)
        for suffix in ["level","ammo","baseammo","attackspeed","speed","damage","picks_per_volley","volley_delay"]:
            var field := key+"_"+str(suffix)
            if field in hero:
                snapshot[field] = hero.get(field)
        var timer_names: Array = {
            "beer":["beerAttackTimer"], "mosh":["moshAttackTimer"],
            "iceSpikes":["iceSpikesAttackTimer"], "razorpick":["RazorAttackTimer","RazorTimer"]
        }.get(base, [])
        for prop in timer_names:
            if hero.get(prop):
                snapshot[prop] = hero.get(prop).wait_time
    initial[base] = snapshot

func rank_of(hero, base: String) -> int:
    var rank := 0
    for item in hero.collected_upgrades:
        if hero._base_name(item) == base:
            rank = maxi(rank, hero._level_suffix(item))
    return rank

func set_rank(hero, base: String, rank: int) -> String:
    if not DB.UPGRADES.has(base+"1") or rank < 0 or (rank > 0 and not DB.UPGRADES.has(base+str(rank))):
        return "Invalid rank"
    if hero.ascensions.spent.has(base):
        return "Already evolved this run"
    var weapon: bool = DB.UPGRADES[base+"1"].type == "weapon"
    var slots = hero.collectedWeapons if weapon else hero.collectedUpgrades
    var old := rank_of(hero,base)
    if rank == old:
        return "Already at that rank"
    if weapon and rank>0 and hero.silent_run:return "Silent String is active"
    if weapon and old==0 and hero._owned_bases_count(slots)>=hero.weapon_capacity():return "Weapon limit reached. Raise it or remove a weapon."
    if not weapon and old == 0 and hero._owned_bases_count(slots) >= 6:
        return "Six slots full. Set an item to 0 first."
    remember(hero,base)
    if weapon and old > 0:
        hero.retire_weapon(base)
        if base == "javelin":
            for horn in hero.javelinBase.get_children():
                hero.javelinBase.remove_child(horn)
            hero.javelinBase.show()
    for field in initial[base]:
        if field.ends_with("Timer"):
            hero.get(field).wait_time = initial[base][field]
        else:
            hero.set(field,initial[base][field])
    for item in hero.collected_upgrades.duplicate():
        if hero._base_name(item) == base:
            hero.collected_upgrades.erase(item)
    if rank == 0:
        for slot in slots.get_children():
            if slot.get("upgrade") != null and hero._base_name(slot.upgrade) == base:
                slots.remove_child(slot)
                slot.queue_free()
    for n in range(1,rank+1):
        hero.upgrade_character(base+str(n),true)
    if base == "stage_magnet":
        hero._update_pickup_radius()
    if base == "iron_will":
        hero.hp = min(hero.hp,hero.maxhp)
        hero.healthBar.max_value = hero.maxhp
        hero.healthBar.value = hero.hp
    hero.attack()
    return "%s   /   %s" % [DB.UPGRADES[base+"1"].displayname, "Removed" if rank == 0 else "Rank "+str(rank)]

const GATES = preload("res://Utility/enemy_spawner.gd").MINIBOSS_TIMES
const FINAL := 1180
const LEAD := 10

func jump(tree: SceneTree, gate: int = FINAL) -> String:
    var spawner = tree.get_first_node_in_group("enemy_spawner")
    if not spawner or not spawner.timer:
        return "No active stage clock"
    if gate != FINAL and gate not in GATES:
        return "Unknown encounter"
    if spawner.boss_spawned or spawner.time >= gate or spawner._miniboss_spawned.has(gate):
        return "Encounter already reached. Choose a later one."
    if spawner.time < gate - LEAD:
        spawner.time = gate - LEAD
        spawner.changetime.emit(spawner.time)
        spawner.timer.start()
    elif spawner.timer.is_stopped():
        spawner.timer.start()
    var title := "Final boss" if gate == FINAL else "Mini-boss %d" % (GATES.find(gate)+1)
    return "%s in %ds after resuming" % [title,gate-spawner.time]

func special(hero,id:int)->String:
    if not OS.is_debug_build() or hero.get_node("/root/Global").career.slot!="Sandbox" or id<0 or id>=26:return "Practice only"
    if hero.silent_run:return "Silent String is active"
    var a=hero.ascensions
    if id in a.active:return "Already equipped"
    var parts=[id] if id<19 else BOOK.UNIONS[id-19].slice(0,2)
    var keep=BOOK.ROWS[parts[0]][0]
    var slots=hero.collectedWeapons
    var first=null
    var other=null
    for i in parts:
        var base=BOOK.ROWS[i][0]
        if a.spent.has(base) and i not in a.active:return "Already part of another union"
        for slot in slots.get_children():
            if slot.get("upgrade")!=null and hero._base_name(slot.upgrade)==base:
                if base==keep:first=slot
                else:other=slot
    if first==null:
        if other!=null:other.set_upgrade(keep+"1")
        elif hero._owned_bases_count(slots)>=hero.weapon_capacity():return "Weapon limit reached. Raise it or remove a weapon."
        else:hero.adjust_gui_collection(keep+"1")
    for i in parts:
        if i in a.active:continue
        var base=BOOK.ROWS[i][0]
        if rank_of(hero,base)==0:hero.collected_upgrades.append(base+"1")
        if not a.ascend(i,true):return "Evolution blocked"
    if id>=19 and not a.ascend(id):return "Union blocked"
    return "Equipped   /   "+BOOK.title(id)
