extends "res://Tests/last_chord.gd"
const E=preload("res://Career/encore.gd")
class Musician extends Hero:
    var drops=[]
    var experience_level=1

func run():
    var w=root.get_node("Global")
    var c=w.career
    var who="axel_sprite.png"
    assert(E.arm(c,"rush")==null and not w.switch_campaign(true))
    for stage in P.stops():
        assert(c.begin(stage,who) and c.finish("win"))
    assert(c.begin("finale",who) and c.finish("win","standard"))
    w.add_gold(777)
    var funds=w.gold
    var runs=c.data.totals.runs
    var order=[P.stops()[6],P.stops()[2]]
    assert(not E.ready(c,order,2) and not E.ready(c,order+order,0))
    change_scene_to_file(w.GARAGE)
    await frames()
    var room=current_scene
    room.show_page("encore")
    check_layout(room)
    await click(room.buttons[2])
    assert(room.page=="setlist")
    await click(room.buttons[7])
    await click(room.buttons[3])
    assert(room.queue==order)
    check_layout(room)
    assert(E.compose(c,order,1))
    for i in [0,1,1]:
        w.career=E.arm(c,"setlist")
        var guest=w.career
        assert(guest and not guest.begin(order[1-i],who,false,1))
        assert(guest.begin(order[i],who,false,1))
        w.add_gold(100)
        guest.live_seconds=9.5
        guest.slain()
        var lost=i==1 and c.data.encore.last.outcome=="win"
        assert(guest.finish("loss" if lost else "win"))
        w.title_return()
        assert(w.gold==funds and c.data.totals.runs==runs)
        assert(c.load_slot(c.slot,w.META_UPGRADES,c.root))
        if i==0:
            room.d=c.data
            room.confirm_set()
            assert(room.page=="replace")
            check_layout(room)
            await pad("ui_cancel")
            assert(room.page=="setlist")
    var k=E.key_for("setlist",c.data.encore)
    assert(c.data.encore.records[k].fast==19000 and E.arm(c,"setlist")==null)
    for kind in ["rush","endless"]:
        current_scene.queue_free()
        await frames()
        w.career=E.arm(c,kind)
        assert(w.career.begin("finale",who))
        var a=Arena.instantiate()
        var h=Musician.new()
        h.name="Player"
        h.position=Vector2(320,225)
        a.add_child(h)
        root.add_child(a)
        current_scene=a
        a.set_physics_process(false)
        for i in range(12 if kind=="rush" else 25):
            a.wait=0
            a._physics_process(0.02)
            assert(a.lead.index==i%12)
            a.spawn=0
            a._physics_process(0.02)
            if kind=="rush": assert(a.enemies.size()==1)
            a.lead._on_hurt_box_hurt(999999,Vector2.ZERO,0)
            await process_frame
        if kind=="rush":
            a.wait=0
            a._physics_process(0.02)
            for phase in [1,2,3]:
                assert(a.move==phase)
                a.lead.guard=0
                a.lead._on_hurt_box_hurt(999999,Vector2.ZERO,0)
        else:
            assert(a.lap==2 and a.restored==1 and not w.career.finish("win"))
            assert(w.career.finish("loss"))
            w.return_home(true)
        await frames(8)
        assert(current_scene.page=="encore" and w.career==c)
        check_layout(current_scene)
        assert(c.data.encore.records[kind].best==(13 if kind=="rush" else 25))
        assert(c.data.totals.runs==runs and c.data.endings.standard==1)
    room=current_scene
    room.show_page("plus",1)
    check_layout(room)
    var base=[FileAccess.get_file_as_bytes(c.path(0)),FileAccess.get_file_as_bytes(c.path(1))]
    await click(room.buttons[0])
    var plus=w.career
    assert(plus.plus and plus.data.tour.is_empty() and plus.data.fame==0)
    assert(plus.data.gold==funds and plus.data.guitars==c.data.guitars and plus.data.performers==c.data.performers)
    assert(plus.begin(order[0],who) and plus.finish("win"))
    assert(w.switch_campaign(false) and not w.switch_campaign(true))
    assert(w.career.data.tour.size()==12 and w.career.data.encore.records.rush.fast>0)
    for i in 2: assert(FileAccess.get_file_as_bytes(c.path(i))==base[i])
    assert(w.switch_campaign(false) and w.career.data.tour==[order[0]])
    assert(w.switch_campaign(false))
    w.switch_profile("Sandbox")
    assert(E.unlocked(w.career) and E.ready(w.career,P.stops(),2))
    await create_timer(0.45).timeout
    print("PASS R7B Rush, two Endless laps, setlist retry, records, NG+ isolation and resume")
    quit()
