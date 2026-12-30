extends SceneTree
const Book=preload("res://Ascension/catalog.gd")
class TestPlayer extends Node2D:
    var hp:=80
    var collected_upgrades:=[]
    var upgrade_options:=[]
    var reward:=""
    var collectedWeapons:=Node.new()
    func get_random_item():
        var options=["ampwave1","armor1","tome1"]
        var picked=options[upgrade_options.size()]
        upgrade_options.append(picked)
        return picked
    func upgrade_character(id):
        reward=id
    func retire_weapon(_key):
        pass

func _initialize():
    create_timer(12.0,true).timeout.connect(func(): quit(1))
    check.call_deferred()

func check():
    var view:=SubViewport.new()
    view.size=Vector2i(640,360)
    root.add_child(view)
    var hero:=TestPlayer.new()
    view.add_child(hero)
    hero.add_child(hero.collectedWeapons)
    var fight=load("res://Ascension/combat.gd").new()
    fight.name="Ascensions"
    hero.add_child(fight)
    fight.set_physics_process(false)
    var cases=load("res://Ascension/cases.gd").new()
    hero.add_child(cases)
    cases.drop(Vector2.ZERO)
    cases.show_rewards(cases.drops[0])
    var board=cases.board
    assert(paused and cases.buttons.size()==3 and not board.revealed)
    assert(hero.upgrade_options.is_empty())
    await create_timer(0.72,true).timeout
    assert(board.popped and board.revealed and board.content.modulate.a>0.99)
    assert(cases.buttons[0].has_focus())
    for dims in [Vector2i(640,360),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(360,640)]:
        view.size=dims
        await process_frame
        await process_frame
        var mid=Vector2(dims)/2
        assert(cases.menu.size==Vector2(dims))
        for b in cases.buttons+[board.later]:
            var bounds:Rect2=b.get_global_rect()
            assert(absf(bounds.get_center().x-mid.x)<1.0 and Rect2(Vector2.ZERO,Vector2(dims)).encloses(bounds))
        assert(cases.buttons[2].get_global_rect().end.y < board.later.get_global_rect().position.y)
    var click:=InputEventMouseButton.new()
    click.button_index=MOUSE_BUTTON_LEFT
    click.position=board.later.get_global_rect().get_center()
    click.pressed=true
    view.push_input(click,true)
    click.pressed=false
    view.push_input(click,true)
    assert(not paused and cases.drops.size()==1 and cases.drops[0].has_meta("later"))
    view.size=Vector2i(640,360)
    cases.show_rewards(cases.drops[0])
    cases.buttons[1].pressed.emit()
    assert(hero.reward=="armor1" and not paused and cases.drops.is_empty())
    for i in 5:
        var row=Book.ROWS[i]
        hero.collected_upgrades.append_array([row[0]+("5" if i==1 else "4"),row[1]])
    cases.drop(Vector2.ZERO)
    cases.show_rewards(cases.drops[0])
    board=cases.board
    board._process(0.8)
    assert(board.pages==2 and cases.buttons.size()==5)
    var nav:=InputEventAction.new()
    nav.action="ui_right"
    nav.pressed=true
    view.push_input(nav,true)
    assert(board.page==1 and cases.buttons[3].has_focus() and not cases.buttons[0].visible)
    nav.action="ui_down"
    view.push_input(nav,true)
    assert(cases.buttons[4].has_focus())
    nav.action="ui_accept"
    view.push_input(nav,true)
    nav.pressed=false
    view.push_input(nav,true)
    assert(fight.active==[4] and cases.drops.is_empty())
    hero.collected_upgrades.clear()
    fight.active=[16,3]
    cases.drop(Vector2.ZERO)
    cases.show_rewards(cases.drops[0])
    cases.board._process(0.8)
    assert(cases.buttons.size()==1 and cases.buttons[0].get_global_rect().get_center().distance_to(Vector2(320,190))<1)
    cases.buttons[0].pressed.emit()
    assert(fight.active==[19] and not paused)
    view.free()
    print("CHEST_PASS centered=6 cards=1,3,5 deferred upgrade evolution union")
    quit()
