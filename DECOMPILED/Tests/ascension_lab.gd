extends SceneTree

# godot --headless --path DECOMPILED -s Tests/ascension_lab.gd
const Book = preload("res://Ascension/catalog.gd")
class Dummy extends Node2D:
    var hp := 1000000
    var _is_charmed := false
    var _status_effects := {}
    func _on_hurt_box_hurt(n,_d,_k,_w):
        hp -= n
    func _apply_status_effect(kind,_duration,_params):
        if kind=="charm":
            _is_charmed = true
    func kill_by_facemelt(_xp):
        hp = 0

class Slot extends Control:
    var texture_node := TextureRect.new()
    var upgrade: String
    func _ready():
        add_child(texture_node)

class Hero extends Node2D:
    var hp := 80
    var maxhp := 100
    var damage_multiplier := 1.0
    var additional_attacks := 0
    var effect_duration_multiplier := 1.0
    var spell_size := 0.0
    var spell_cooldown := 0.0
    var _weapon_disabled := false
    var collected_upgrades := []
    var collectedWeapons := Node.new()
    var upgrade_options := []
    var retired := []
    var reward := ""
    func _base_name(s):
        return s.left(-1)
    func retire_weapon(s):
        retired.append(s)
    func get_random_item():
        if upgrade_options.is_empty():
            upgrade_options.append("facemelt1")
            return "facemelt1"
        return null
    func upgrade_character(s):
        reward = s
    func heal(n):
        hp = mini(maxhp,hp+n)
    func get_effective_crit_chance():
        return 0.0
    func get_effective_crit_damage_multiplier():
        return 1.5

func _initialize():
    run.call_deferred()

func run():
    seed(20261229)
    root.content_scale_size = Vector2i(640,360)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
    var db = root.get_node("UpgradeDb").UPGRADES
    var player := Hero.new()
    root.add_child(player)
    player.position = Vector2(150,145)
    player.add_child(player.collectedWeapons)
    var fight = load("res://Ascension/combat.gd").new()
    fight.name = "Ascensions"
    player.add_child(fight)
    var cases = load("res://Ascension/cases.gd").new()
    player.add_child(cases)
    cases.drop(player.position)
    cases.show_rewards(cases.drops[0])
    assert(paused and cases.buttons.size()==1)
    cases.buttons[0].pressed.emit()
    assert(not paused and player.reward=="facemelt1")
    for i in 19:
        var row = Book.ROWS[i]
        var key = row[0]+("5" if i==1 else "4")
        assert(db[key].type=="weapon" and db[row[1]].type=="upgrade")
        assert(Book.eligible([key],[],{}).is_empty())
        assert(Book.eligible([row[1]],[],{}).is_empty())
        assert(Book.eligible([key,row[1]],[],{})==[i])
        player.collected_upgrades.append_array([key,row[1]])
        var slot := Slot.new()
        slot.upgrade = key
        player.collectedWeapons.add_child(slot)
        if i == 0:
            cases.drop(player.position)
            cases.show_rewards(cases.drops[0])
            cases.choose(null)
            assert(cases.drops.size()==1 and not paused)
            cases.show_rewards(cases.drops[0])
            cases.buttons[0].pressed.emit()
            assert(fight.active == [0] and cases.drops.is_empty())
        else:
            assert(fight.ascend(i))
        assert(not fight.ascend(i))
        assert(slot.texture_node.texture != null)
    for i in range(19,26):
        assert(fight.ascend(i))
        assert(not fight.ascend(i))
    assert(fight.union_count()==7 and player.collectedWeapons.get_child_count()==12)
    assert(Book.eligible(player.collected_upgrades,fight.active,fight.spent).is_empty())
    var boss := Dummy.new()
    boss.set_meta("case_gate",300)
    root.add_child(boss)
    boss.position = player.position+Vector2(35,0)
    boss.add_to_group("enemy")
    for i in 26:
        fight.active = [i]
        fight.spent.clear()
        for part in ([i] if i<19 else Book.UNIONS[i-19].slice(0,2)):
            fight.spent[Book.ROWS[part][0]] = true
        fight.spills.clear()
        fight.fields.clear()
        fight.cooldowns.clear()
        fight.jobs.clear()
        fight.souls_until = 0
        boss.hp = 1000000
        for tick in 1200:
            fight._physics_process(1.0/60)
        var lost = 1000000-boss.hp
        assert(lost>0 and not boss._is_charmed and fight.fx.size()<=fight.MAX_FX)
        print(Book.title(i)," | 20s stationary boss damage ",lost)
    var mob := Dummy.new()
    root.add_child(mob)
    mob.position = player.position
    mob.add_to_group("enemy")
    fight.scan()
    fight.cast(0,0)
    assert(mob.hp==0 and boss.hp>0)
    fight.jobs.clear()
    fight.active = [1,2,3,4,8,15]
    fight.cooldowns.clear()
    fight.spent = {"galdr":true,"rebellion":true,"bass":true,"beer":true,"tornado":true,"razorpick":true}
    for i in 500:
        var crowd := Dummy.new()
        root.add_child(crowd)
        crowd.position = Vector2(randf_range(1,630),randf_range(1,350))
        crowd.add_to_group("enemy")
    var started := Time.get_ticks_msec()
    for tick in 600:
        fight._physics_process(1.0/60)
        fight._process(1.0/60)
        assert(fight.fx.size()<=72 and fight.allies.size()<=25)
    print("500 dummies, six weapons, 10 simulated seconds, CPU ms ",Time.get_ticks_msec()-started)
    await process_frame
    await process_frame
    print("PASS recipes=19 unions=7 fallback deferred_open HUD duplicate_guard boss_immunity damage fx_cap")
    quit()
