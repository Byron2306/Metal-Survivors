extends SceneTree
class Dummy extends Node2D:
    var hp=100000
    var boss_resource_paths=[]
    var _status_effects={}
    func _apply_status_effect(k,d,p):_status_effects[k]=true
    func _on_hurt_box_hurt(amount,a,b,c):hp-=amount
func _initialize():call_deferred("run")
func run():
    var w=root.get_node("Global")
    w.switch_profile("Sandbox")
    var hall=load("res://Symphony/hall.tscn")
    var db=load("res://Player/native.gd")
    var count=0
    for rank in [1,5,10]:
        for id in db.TEXT:
            w.free_play=true
            w.selected_level="res://Symphony/hall.tscn"
            w.selected_character="res://Symphony/seraphina_sprite.png" if id=="seraphina" else "res://Textures/Player/"+id+"_sprite.png"
            w.career.data.preview={id:rank}
            assert(w.career.Crew.kit(w.career.data,id).level==rank)
            w.career.data.run={}
            var stage=hall.instantiate()
            root.add_child(stage)
            current_scene=stage
            var h=stage.get_node("Player")
            h.opening.clear()
            h.opening_waits=false
            for j in 3:await process_frame
            paused=true
            var s=h.soul
            assert(s.id==id and s.tier==int(rank>=5)+int(rank>=10) and get_first_node_in_group("player")==h)
            var e=Dummy.new()
            stage.add_child(e)
            e.global_position=h.global_position
            e.add_to_group("enemy")
            for k in 3:
                var d=Dummy.new()
                stage.add_child(d)
                d.global_position=e.global_position
                d.add_to_group("enemy")
            for k in ["speed","tome","power_chord","scroll","blood_oath","stage_magnet"]:h.debug_add_full_upgrade(k,"upgrade")
            var earned=0
            for i in 100:earned+=s.earned(1)
            assert(earned==(85 if id=="kyle" else (120 if id=="aiden" else 100)))
            var tier=s.tier
            var prior=s.bursts
            match id:
                "stryker":
                    assert(absf(h.movement_speed-0.85*(60*(1+0.05*w.get_meta_level("meta_speed"))+80))<0.01)
                    for i in 12:s.hit(e,100,"pick",false)
                "axel":
                    for i in 12:s.slain(e)
                    assert(is_equal_approx(s.tempo(),1.0-0.02*[5,8,12][tier]))
                    s._process(2.1)
                    assert(s.tempo()==1)
                    seed(1402)
                    h.luck_base=0.25
                    h.luck_run_bonus=0
                    h.crit_chance=0.1
                    assert(is_equal_approx(h.get_effective_crit_chance(),0.125))
                    var base=s.crits
                    for n in 10000:db.strike(h,e,100,"pick",true)
                    var low=s.crits-base
                    h.add_run_luck(0.75)
                    for n in 10000:db.strike(h,e,100,"pick",true)
                    var high=s.crits-base-low
                    assert(low>1000 and low<1500 and high>1750 and high<2250)
                    var r=s.rolls
                    for n in 1000:assert(db.strike(h,e,100,"burn",false)==100)
                    assert(s.rolls==r)
                    var a=h.ascensions
                    var before=s.rolls
                    a.hit(e,10,10,"toxic")
                    a.hit(e,10,10,"blast",true)
                    assert(s.rolls==before+1)
                    var j=a.jobs.size()
                    a.schedule(0,10,10,h.global_position,82,65,"blast")
                    a.schedule(0.4,10,10,h.global_position,68,6,"toxic")
                    assert(a.jobs[j].direct and not a.jobs[j+1].direct)
                    print("LUCK_PASS crits per 10000 ",low," -> ",high," persistent rolls 0")
                "lucias":
                    assert(is_equal_approx(1+h.spell_size,1.2*(1.4+0.05*w.get_meta_level("meta_area"))))
                    for i in (4 if tier==0 else 3):s.hit(e,100,"pick",false)
                    assert(e._status_effects.has("freeze"))
                    s.slain(e)
                "brutus":
                    h.hp=1
                    assert(s.hit(e,100,"pick",false)==[120,130,145][tier])
                "aiden":s.levelled()
                "doug":
                    s._process(1)
                    assert(s.hit(e,100,"pick",false)==[120,135,150][tier])
                "jesse":
                    for i in 20:s.slain(e)
                    assert(is_equal_approx(s.bonus(),[0.08,0.14,0.20][tier]))
                    s.incoming(1)
                    assert(s.bonus()==0)
                "malcolm":
                    s.incoming(10)
                    assert(s.incoming(10)==(6 if tier==2 else 8))
                "xavier":
                    s.hit(e,100,"a",false)
                    assert(s.hit(e,100,"b",false)==[112,122,132][tier])
                "kyle":s.incoming(15)
                "laurelei":
                    s._process(0.4)
                    assert(s.hit(e,100,"pick",false)==[120,130,145][tier])
                "artie":
                    for i in [19,15,11][tier]:
                        h.position.x+=10 if i%2==0 else -10
                        s._process(0.1)
                "seraphina":
                    s.stacks=0
                    for i in (5-tier):s.cast()
            s._process(1.1)
            if id in ["aiden","stryker","kyle","artie","seraphina"] or (id=="malcolm" and tier>0) or (id=="lucias" and tier==2):
                assert(s.bursts>prior and e.hp<100000)
            if id=="stryker":assert(e.has_meta("overclock_until")== (tier==2))
            print("CHECK M",rank," ",id," speed=",h.movement_speed," area=",1+h.spell_size," ",s.TEXT[id][0])
            count+=1
            stage.queue_free()
            await process_frame
            await process_frame
            paused=false
    assert(count==39)
    print("TRAITS_PASS 39")
    for i in 48:
        await process_frame
        OS.delay_msec(12)
    quit()
