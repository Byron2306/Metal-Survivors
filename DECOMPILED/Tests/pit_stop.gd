extends SceneTree
const Menu = preload("res://Player/GUI/pause_menu.gd")
class Hero extends Node2D:
    var spell_size := 0.0
    var projectile_speed_multiplier := 1.0
    var damage_multiplier := 1.4
    var effect_duration_multiplier := 1.0
    var time := 969
    var experience_level := 13
    var hp := 63
    var maxhp := 90
    var armor := 4
    var additional_attacks := 2
    var spell_cooldown := 0.15
    var movement_speed := 84.0
    var collectedWeapons := Control.new()
    var collectedUpgrades := Control.new()
    var sprite := Sprite2D.new()
class Slot extends Control:
    var texture_node := TextureRect.new()

func _initialize():
    run.call_deferred()
    create_timer(15.0,true).timeout.connect(func(): quit(1))

func click(b:Button):
    for down in [true,false]:
        var event := InputEventMouseButton.new()
        event.position = b.get_global_rect().get_center()
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = down
        root.push_input(event,true)
        await process_frame

func run():
    var hero := Hero.new()
    root.add_child(hero)
    hero.add_to_group("player")
    hero.add_child(hero.sprite)
    hero.sprite.texture = load("res://Textures/Metal/Band/xavier.png") if ResourceLoader.exists("res://Textures/Metal/Band/xavier.png") else null
    hero.sprite.hframes = 5
    hero.add_child(hero.collectedWeapons)
    hero.add_child(hero.collectedUpgrades)
    for name in ["bomb_banger","razorpick","beer","corpse_rain","ampwave","bass","armor","speed","ring","scroll","resonance_pedal","tome"]:
        var slot := Slot.new()
        var group := hero.collectedWeapons if hero.collectedWeapons.get_child_count()<6 else hero.collectedUpgrades
        group.add_child(slot)
        slot.add_child(slot.texture_node)
        slot.texture_node.texture = load("res://Textures/Metal/Base/"+name+".png")
        assert(slot.texture_node.texture != null)
    var menu = load("res://Player/GUI/pause_menu.tscn").instantiate()
    root.add_child(menu)
    await process_frame
    assert(not menu.visible and not menu.layer.visible)
    for n in 1000:
        Menu.add_damage("Bomb Banger",8)
    for n in 13:
        Menu.add_damage("weapon_"+str(n),15000+n)
    assert(menu.panel.get_child_count() == 0)
    Menu.enemies_killed = 1394
    Menu.coins_collected = 482
    Menu.containers_smashed = 17
    var flags := [0,0]
    menu.resume_requested.connect(func(): flags[0]+=1)
    menu.quit_requested.connect(func(): flags[1]+=1)
    paused = true
    menu.open()
    await process_frame
    var original:Vector2 = menu.shade.size
    for res in [Vector2(640,360),Vector2(1280,720),Vector2(1920,1080),Vector2(800,600),Vector2(2560,1080),Vector2(480,320)]:
        menu.shade.size = res
        menu.layout()
        var rect:Rect2 = menu.panel.get_global_rect()
        assert(rect.get_center().distance_to(res*0.5) < 1.0)
        assert(Rect2(Vector2.ZERO,res).encloses(rect))
        for child in menu.panel.get_children():
            assert(rect.grow(1).encloses(child.get_global_rect()))
    menu.shade.size = original
    menu.layout()
    await process_frame
    assert(menu.controls[0].has_focus())
    var right := InputEventAction.new()
    right.action = "ui_right"
    right.pressed = true
    root.push_input(right,true)
    await process_frame
    assert(menu.controls[1].has_focus())
    await click(menu.controls[1])
    assert(menu.page == 0)
    await click(menu.controls[3])
    assert(menu.page == 1)
    await click(menu.controls[-1])
    assert(menu.confirming and flags[1]==0)
    var cancel := InputEventAction.new()
    cancel.action = "ui_cancel"
    cancel.pressed = true
    root.push_input(cancel,true)
    await process_frame
    assert(not menu.confirming and flags[0]==0)
    await click(menu.controls[-1])
    await click(menu.controls[-1])
    assert(flags[1]==1)
    menu.close()
    menu.open()
    root.push_input(cancel,true)
    assert(flags[0]==1)
    menu.close()
    paused = false
    menu.free()
    for i in 4:
        var pick = load("res://Player/Attack/razor_pick.tscn").instantiate()
        root.add_child(pick)
        pick.initialize(Vector2.RIGHT,i % 3)
        assert(pick.sprite.texture.resource_path.ends_with("pick_%d.png"%i))
        assert(pick.sprite.texture.get_size()*pick.sprite.scale == Vector2(18,16))
        pick.free()
    var bomb = load("res://Player/Attack/bomb_banger.tscn").instantiate()
    bomb.get_node("AudioStreamPlayer2D").stream = null
    root.add_child(bomb)
    var animation = bomb.animated_sprite
    assert(animation.animation == &"banger")
    bomb.force_explode()
    var frames = animation.sprite_frames
    assert(frames.get_frame_count("bomb") == 13 and frames.get_animation_speed("bomb")==12.0)
    assert(not frames.get_animation_loop("bomb") and not bomb.damage_timer.is_stopped())
    for i in 13:
        var f = frames.get_frame_texture("bomb",i)
        assert(f.atlas.resource_path.ends_with("inferno.png") and f.region == Rect2(128*i,0,128,128))
    await create_timer(1.4).timeout
    assert(not is_instance_valid(bomb))
    hero.free()
    print("PIT_PASS sizes=6 clicks cancel confirmation picks=4 blast=13 cleanup")
    quit()
