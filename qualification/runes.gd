extends SceneTree

class Target extends Node2D:
    var hp=10000
    var _is_charmed=false
    func _on_hurt_box_hurt(d,a,k,n):hp-=d

func _initialize():call_deferred("run")
func fail(reason):
    print("FAIL ",reason)
    quit(1)
func run():
    seed(1419)
    var w=root.get_node("Global")
    w.switch_profile("Sandbox")
    w.free_play=true
    w.selected_level="res://Symphony/hall.tscn"
    w.selected_character="res://Symphony/seraphina_sprite.png"
    var stage=load(w.selected_level).instantiate()
    root.add_child(stage)
    current_scene=stage
    var h=stage.get_node("Player")
    h.opening.clear()
    h.opening_waits=false
    h.debug_god_mode=true
    for i in 5:await process_frame
    get_first_node_in_group("enemy_spawner").timer.stop()
    h.guitars.first=false
    h.guitars.prompt=false
    h.guitars.menu.close_rack()
    paused=false
    var group="placed_galdr_zone_"+str(h.get_instance_id())
    var chant=load("res://Player/Attack/galdr_chant.tscn").instantiate()
    chant.set_level(1)
    h.add_child(chant)
    for i in 12:await process_frame
    var zones=get_nodes_in_group(group)
    if zones.size()!=1:return fail(["first rune",zones.size()])
    var first=zones[0].get_instance_id()
    zones[0]._on_lifetime_timer_timeout()
    for i in 40:await process_frame
    zones=get_nodes_in_group(group)
    if zones.size()!=1 or zones[0].get_instance_id()==first:return fail("cycle")
    chant.queue_free()
    zones[0].queue_free()
    for i in 3:await process_frame
    print("BASE_PASS normal rune and recast")
    # Cancel the second sound and the next rune while both delays are pending.
    for attempt in 12:
        var interrupted=load("res://Player/Attack/galdr_chant.tscn").instantiate()
        h.add_child(interrupted)
        interrupted.start_cycle()
        var interrupted_zones=get_nodes_in_group(group)
        if interrupted_zones.size()!=1:return fail("interruption setup")
        interrupted_zones[0]._on_lifetime_timer_timeout()
        var pending=[]
        for child in interrupted.get_children():
            if child.has_meta("rune_delay"):pending.append(weakref(child))
        if pending.size()!=2:return fail(["pending delays",pending.size()])
        interrupted.queue_free()
        for frame in 2:await process_frame
        for ref in pending:
            if ref.get_ref()!=null:return fail("timer outlived chant")
    for frame in 22:await process_frame
    if get_node_count_in_group(group)!=0:return fail("post-retirement recast")
    print("CANCEL_PASS 12 interrupted chants, 24 pending delays freed")
    for visit in 25:
        var temp=load("res://Player/Attack/galdr_chant.tscn").instantiate()
        h.add_child(temp)
        for rank in range(1,6):temp.set_level(rank)
        temp.queue_free()
        for i in 2:await process_frame
        if get_node_count_in_group(group)!=0:return fail(["retired rune",visit])
    h.debug_add_full_upgrade("resonance_pedal","upgrade")
    h.debug_add_full_upgrade("galdr","weapon")
    var a=h.ascensions
    if not a.ascend(1):return fail("Ragnarok unavailable")
    for i in 4:await process_frame
    if get_node_count_in_group(group)!=0 or h.shot_budget.counts.get("galdr_zone",0)!=0:return fail("stray rune after evolution")
    print("RETIRE_PASS 130 deferred starts across 26 retirements")
    var target=Target.new()
    stage.add_child(target)
    target.global_position=h.global_position+Vector2(40,0)
    a.enemies.clear()
    a.enemies.append(target)
    a.jobs.clear()
    a.cast(1,1)
    var sequence=[]
    for j in a.jobs:sequence.append(j.kind)
    if sequence!=["fire","freeze","bolt","hit","blast"]:return fail(sequence)
    target.add_to_group("enemy")
    for i in 52:await process_frame
    if target.hp>=10000:return fail("no damage")
    print("RAGNAROK_PASS ",sequence," target HP ",target.hp)
    stage.free()
    for i in 48:
        await process_frame
        OS.delay_msec(12)
    if get_node_count_in_group("enemy") or get_node_count_in_group("player"):return fail("drain")
    print("GALDR_PASS")
    quit()
