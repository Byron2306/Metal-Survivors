extends SceneTree
const Rig = preload("res://Guitars/rig.gd")
class Target extends Node2D:
    var hp:=10000
    var _is_charmed:=false
    var frozen:=0.0
    func _on_hurt_box_hurt(n,_a,_b,_c): hp-=n
    func _apply_status_effect(_e,d,_p): frozen=d

func _initialize():
    create_timer(12.0,true).timeout.connect(func(): quit(1))
    run.call_deferred()

func key(code):
    var ev:=InputEventKey.new()
    ev.keycode=code
    ev.pressed=true
    root.push_input(ev)
    ev.pressed=false
    root.push_input(ev)

func run():
    var hero=CharacterBody2D.new()
    root.add_child(hero)
    hero.set_script(load("res://Player/player.gd"))
    hero.set_physics_process(false)
    hero.ascensions.name="Ascensions"
    hero.add_child(hero.ascensions)
    hero.add_child(hero.cases)
    hero.healthBar=ProgressBar.new()
    hero.add_child(hero.healthBar)
    var rig=Rig.new()
    var path="user://test_guitars_%d.cfg"%Time.get_ticks_usec()
    rig.save_path=path
    hero.guitars=rig
    hero.add_child(rig)
    rig.set_physics_process(false)
    var enemy:=Target.new()
    root.add_child(enemy)
    enemy.add_to_group("enemy")
    enemy.position=Vector2(65,0)
    await process_frame
    await process_frame
    assert(paused and rig.menu.opened and rig.owned.size()==3)
    assert(not rig.equip(4))
    if OS.is_debug_build():
        key(KEY_F8)
        assert(rig.menu.preview)
        key(KEY_F8)
        assert(not rig.menu.preview)
    key(KEY_ENTER)
    assert(not paused and rig.equipped==[0])
    assert(not rig.equip(1))
    hero.position=Vector2(46,0)
    rig._physics_process(0.05)
    assert(rig.marks.size()==1)
    rig._physics_process(0.6)
    assert(enemy.hp==9974)
    key(KEY_G)
    assert(paused and rig.menu.opened)
    key(KEY_ESCAPE)
    assert(not paused)
    hero.collectedWeapons=Node.new()
    hero.add_child(hero.collectedWeapons)
    hero.AmpWaveAttackTimer=Timer.new()
    hero.add_child(hero.AmpWaveAttackTimer)
    hero.collected_upgrades.append_array(["ampwave4","power_chord5"])
    hero.cases.drop(hero.position)
    hero.cases.show_rewards(hero.cases.drops[0])
    hero.cases.choose(null)
    assert(rig.cases==0)
    hero.cases.show_rewards(hero.cases.drops[0])
    hero.cases.choose(17)
    assert(rig.cases==1 and 17 in hero.ascensions.active)
    await process_frame
    await process_frame
    assert(paused and rig.slots==2 and 4 in rig.owned)
    assert(not rig.equip(0))
    rig.menu.selected=1
    var click:=InputEventMouseButton.new()
    click.position=rig.menu.inset+Vector2(520,330)*rig.menu.factor
    click.button_index=MOUSE_BUTTON_LEFT
    click.pressed=true
    root.push_input(click,true)
    assert(not paused and 1 in rig.equipped)
    hero._on_hurt_box_hurt(10,Vector2.ZERO,0)
    rig._physics_process(0.01)
    assert(hero.hp==80 and enemy.frozen==2.0 and rig.frost>9)
    rig.claimed("food")
    assert(6 in rig.owned and rig.slots==2)
    rig.claimed(21)
    assert(7 in rig.owned and rig.slots==3)
    assert(rig.equip(7) and not rig.equip(5))
    rig.grace=0.0
    hero._on_hurt_box_hurt(100,Vector2.ZERO,0)
    assert(hero.hp==40 and rig.revived and rig.grace==4.0)
    hero.hp=0
    assert(not rig.encore())
    hero.hp=40
    var victim=CharacterBody2D.new()
    root.add_child(victim)
    victim.set_script(load("res://Enemy/enemy.gd"))
    victim.player=hero
    victim._facemelt_drop=0
    var stub=Node2D.new()
    victim.death_anim=PackedScene.new()
    victim.death_anim.pack(stub)
    stub.free()
    victim.death()
    assert(rig.kills==1)
    for n in 99: rig.slain()
    hero.experience_level=15
    rig._physics_process(0.01)
    assert(rig.owned.size()==8)
    rig.equipped=[2,4,6]
    for n in 15: rig.slain()
    var before=enemy.hp
    rig._physics_process(0.01)
    assert(hero.hp==43 and enemy.hp==before-110 and rig.shields==1)
    rig.grace=0
    assert(rig.block() and rig.shields==0)
    rig.equipped=[3,5]
    enemy.position=Vector2(110,0)
    rig._physics_process(0.01)
    before=enemy.hp
    rig._physics_process(1.51)
    assert(enemy.hp==before-70)
    rig.free()
    var restored=Rig.new()
    restored.save_path=path
    hero.guitars=restored
    hero.add_child(restored)
    assert(restored.owned.size()==8 and restored.equipped.is_empty() and restored.slots==1)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    hero.free()
    enemy.free()
    print("GUITAR_PASS perks=8 slots=3 saves input")
    quit()
