extends SceneTree
var test=DisplayServer.get_name()=="headless"
var target=Vector2i(1920,1080)
var axes=["right","down","left","up"]
func _initialize():call_deferred("run")
func fail(reason):
    print("FAIL ",reason)
    quit(1)
func run():
    for t in 5:await process_frame
    var w=root.get_node("Global")
    w.switch_profile("Sandbox")
    w.triple_rack=true
    var living=load("res://World/living.gd")
    living.mode=0
    var book=load("res://Ascension/catalog.gd")
    var compare=OS.get_environment("R14_COMPARE")=="yes"
    var run_index=0
    var presets=[1,0,0,1]
    var vp=root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(vp,true)
    var venues=["hall","level2","world","level3","level4","level5","level6","level7","level8","level9","level10","level11","level12"]
    venues=["hall"]
    for n in venues:
        seed(1414)
        w.free_play=true
        w.selected_level="res://Symphony/hall.tscn" if n=="hall" else "res://World/"+n+".tscn"
        w.selected_character="res://Symphony/seraphina_sprite.png"
        w.career.data.preview={"seraphina":10}
        var stage=load(w.selected_level).instantiate()
        root.add_child(stage)
        current_scene=stage
        var h=stage.get_node("Player")
        h.opening.clear()
        h.opening_waits=false
        h.debug_god_mode=true
        for k in 5:await process_frame
        var s=get_first_node_in_group("enemy_spawner")
        s.timer.stop()
        var menu=get_first_node_in_group("pause_menu")
        if not menu:return fail("no pause menu")
        paused=true
        menu.open()
        if not menu.controls[2].text.begins_with("FX"):return fail("FX button")
        for k in 4:menu.controls[2].pressed.emit()
        menu.close()
        paused=false
        s.crowd_cap=48
        var graphics=get_first_node_in_group("metal_graphics")
        if not graphics:return fail("FX controller missing")
        graphics.select(presets[run_index] if compare else 0)
        graphics.residence=[0.0,0.0,0.0]
        run_index+=1
        var cap=int(s.crowd_cap)
        for gate in s.MINIBOSS_TIMES:s._miniboss_spawned[gate]=true
        var ledger=load("res://Utility/crowd_limit.gd").ledger(s)
        var cpu=[]
        var gpu_ms=[]
        var physics=[]
        var fills=[]
        var enemy_peak=0
        s.time=1160
        h.change_time(1160)
        h.experience_level=80
        var r=h.guitars
        r.first=false
        r.prompt=false
        r.menu.close_rack()
        paused=false
        r.slots=3
        for i in [3,24,28]:
            if i not in r.owned:r.owned.append(i)
            if not r.equip(i):return fail(r.equipped)
        for key in ["power_chord","shred_drive","xp_booster","resonance_pedal","tome","speed"]:h.debug_add_full_upgrade(key,"upgrade")
        var a=h.ascensions
        for i in [9,17,25,15,18,1,14,10]:
            if i<19:h.debug_add_full_upgrade(book.ROWS[i][0],"weapon")
            if not a.ascend(i):return fail([i,h.collected_upgrades])
        h.xp_multiplier=0
        var aria=stage if n=="hall" else stage.get_node("Aria")
        aria.rank=4
        aria.choir()
        var pit=h.get_meta("pit")
        print("LOAD ",n," ",a.active,r.equipped," aria ",aria.evolved)
        var times=[]
        var counts=[]
        var seen=[]
        var draws=[]
        var shots=0
        var start=Time.get_ticks_usec()
        var prev=start
        var warm=4000000 if not test else 2500000
        var duration=15000000 if not test else 6000000
        var refill=0
        var step=-1
        var slow=0
        var frames=Engine.get_frames_drawn()
        while true:
            await process_frame
            var now=Time.get_ticks_usec()
            var elapsed=now-start
            if elapsed>=3000000 and graphics.preset==0:graphics.select(2)
            if elapsed>=5500000 and graphics.preset==2:graphics.select(3)
            if Input.is_key_pressed(KEY_ESCAPE):return fail("cancelled")
            if paused or not aria.evolved or a.active!=[25,15,18,1,14,10] or r.equipped!=[3,24,28]:return fail([paused,a.active,r.equipped,aria.evolved])
            if not test and (root.size!=target or DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_MINIMIZED):return fail("resize/minimize")
            var alive=get_node_count_in_group("enemy")
            enemy_peak=maxi(enemy_peak,alive)
            if alive>cap or ledger.live>24 or ledger.regular>12:return fail("limit")
            if prev-start>=warm:
                times.append(now-prev)
                if now-prev>33333:slow+=1
                shots=maxi(shots,h.shot_budget.live.size())
                if elapsed>=warm+duration:break
            else:frames=Engine.get_frames_drawn()
            prev=now
            var direction=int(elapsed/750000)%4
            if direction!=step:
                if step>=0:Input.action_release(axes[step])
                step=direction
                Input.action_press(axes[step])
            if elapsed<refill:continue
            refill=elapsed+100000
            var old=s.enemy_array.size()
            if elapsed>=warm:
                cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
                gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
                physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
                counts.append(get_node_count_in_group("enemy"))
                draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
                var visible=0
                for e in s.enemy_array:
                    if is_instance_valid(e) and e.sprite.is_visible_in_tree() and e.sprite.texture and root.get_visible_rect().has_point(e.get_global_transform_with_canvas().origin):visible+=1
                seen.append(visible)
            var begin=Time.get_ticks_usec()
            for k in maxi(0,s._normal_limit()-old):
                if get_node_count_in_group("enemy")>=s._normal_limit():break
                s._spawn_from_dynamic_pool()
            if get_node_count_in_group("enemy")<s._wave_limit():s._spawn_special_event()
            for e in s.enemy_array.slice(old):
                e.global_position=pit.spawn_at(e,h.global_position+Vector2.from_angle(randf()*TAU)*randf_range(100,179))
            enemy_peak=maxi(enemy_peak,get_node_count_in_group("enemy"))
            if elapsed>=warm:fills.append((Time.get_ticks_usec()-begin)/1000.0)
        Input.action_release(axes[step])
        times.sort()
        if counts.is_empty():return fail("no samples")
        var details=[]
        for bucket in [cpu,gpu_ms,physics,fills]:
            bucket.sort()
            details.append(snappedf(bucket[bucket.size()>>1],0.01))
        print("PROFILE ",n," ",graphics.NAMES[graphics.preset]," changes=",graphics.changes," seconds(full,balanced,light)=",graphics.residence," cap=",cap," horde=",enemy_peak," hostile=",ledger.peak," median_ms(renderCPU,renderGPU,physics,refill)=",details)
        print("RESULT %s %.1f %.2f %.2f %.1f %.1f %.1f %d %.1f %d %d %d %d"%[n,times.size()*1e6/times.reduce(add),times[ceili(times.size()*0.95)-1]/1000.0,times[ceili(times.size()*0.99)-1]/1000.0,times.back()/1000.0,100.0*slow/times.size(),counts.reduce(add)*1.0/counts.size(),counts.max(),seen.reduce(add)*1.0/seen.size(),shots,draws.max(),times.size(),Engine.get_frames_drawn()-frames])
        if not test and (enemy_peak>cap or enemy_peak<cap-8 or counts.max()<cap*0.5 or seen.max()<cap*0.28 or draws.max()<1 or Engine.get_frames_drawn()-frames<times.size()-2):return fail("invalid load")
        print("LIVE_PASS eligible=",h.soul.rolls," crits=",h.soul.crits," bursts=",h.soul.bursts)
        if h.soul.rolls==0 or h.soul.bursts==0:return fail("live traits")
        stage.free()
        for j in 20:await process_frame
        if get_node_count_in_group("enemy")>0:return fail("drain")
    for j in 32:
        await process_frame
        OS.delay_msec(12)
    print("DONE")
    quit()
func add(x,y):return x+y
