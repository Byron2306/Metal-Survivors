extends "res://Tests/garage.gd"
const Radio=preload("res://Career/legends.gd")
const Lines=preload("res://Career/legend_lines.gd")
class Singer extends Node:
    var guitars=self
    var kills=0
    var hp=100

func run():
    var h=Singer.new()
    root.add_child(h)
    var w=root.get_node("Global")
    var old=w.selected_character
    var original=w.credits_route
    var titles={}
    var eggs={}
    for i in 12:
        var stage=Node2D.new()
        stage.scene_file_path="res://World/"+Radio.P.stops()[i]+".tscn"
        var host=Node.new()
        stage.add_child(host)
        root.add_child(stage)
        for j in 12:
            var name_id=Radio.P.BAND[j]+"_sprite.png"
            var r=Radio.mount(host,h,name_id)
            assert(r.artist==j and r.venue==i and Radio.Art.SHEETS.has(name_id))
            r.tick(3)
            assert(r.active[0]==j)
            r.tick(26)
            assert(r.events.size()==1 and r.events[0][0]!=j)
            r.tick(544)
            assert(r.events.size()==1 and r.events[0][0]!=j)
            r.tick(80)
            assert(r.asking)
            if j==0:
                await frames(2)
                var ev=InputEventKey.new()
                ev.pressed=true
                ev.keycode=KEY_Y
                root.push_input(ev)
                assert(r.branch==0)
            elif j==1:
                r._process(0.3)
                var click=InputEventMouseButton.new()
                click.pressed=true
                click.button_index=MOUSE_BUTTON_LEFT
                click.position=r.card.position+Vector2(305,53)
                root.push_input(click,true)
                assert(r.branch==1)
            else: r.answer(j%2)
            assert(r.active[2]==Lines.CITIES[i][5+j%2])
            for slot in 5:
                r.boss(slot)
                titles[r.active[1]]=true
            assert(r.active[2]==Lines.CITIES[i][7+j%2] and r.events[0][0]==j)
            if j==0: await frames(2)
            r.clear()
            r.tick(118)
            eggs[r.active[2]]=true
            h.kills=669
            r.tick(196)
            assert(r.egg)
            eggs[r.active[2]]=true
            h.kills=0
            r.tick(80)
            r._process(12)
            assert(not r.asking and not r.card.visible)
            r.free()
        stage.free()
        w.selected_character=Radio.P.BAND[i]+"_sprite.png"
        for route in ["normal","secret"]:
            w.credits_route=route
            var credits=load("res://Finale/credits.tscn").instantiate()
            root.add_child(credits)
            assert(credits.pages.size()==7 and credits.pages[3][2]==Lines.PLAYERS[i][7 if route=="secret" else 6])
            credits.free()
    w.selected_character=old
    w.credits_route=original
    assert(titles.size()==60 and eggs.size()==24)
    h.free()
    await frames(6)
    await create_timer(0.55).timeout
    print("LEGENDS_PASS 144 pairings, 60 enemy titles, 24 jokes, 24 epilogues")
    quit()
