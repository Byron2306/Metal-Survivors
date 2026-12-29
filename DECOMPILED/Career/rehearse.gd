extends SceneTree
# External script compatible with unmodified Pit Stop and Foundation.
var output := OS.get_environment("METAL_MEASURE")
var evolved := OS.get_environment("METAL_EVOLVED")=="1"
var hero
var spawner
var samples := {}
var previous := 0
var resume_at := 0
var report := {}
var last_flush := 0

func _initialize():
    var home := OS.get_environment("METAL_TEST_PROFILE")
    if home.is_empty() or not OS.get_user_data_dir().begins_with(home+"/") or output.is_empty():
        quit(2)
        return
    report = {"engine":Engine.get_version_info().string,"evolved":evolved,"phases":{},"status":"waiting for stage"}
    flush()
    var selected := OS.get_environment("METAL_BENCH_STAGE")
    if selected.is_empty():
        change_scene_to_file.call_deferred("res://TitleScreen/menu.tscn")
    elif selected in ["level12","level3","level6"]:
        launch.call_deferred(selected)
    else:
        quit(2)

func launch(selected:String):
    var wallet = root.get_node("Global")
    var tier := int(OS.get_environment("METAL_BENCH_TIER"))
    if tier > 0:
        wallet.switch_profile("Sandbox")
        wallet.pending_tier = tier
    wallet.selected_character = "res://Textures/Player/axel_sprite.png"
    wallet.selected_level = "res://World/"+selected+".tscn"
    if change_scene_to_file("res://World/loading_screen.tscn")!=OK:
        quit(3)

func setup():
    var wallet = root.get_node("Global")
    if "career" in wallet:
        report["difficulty"] = wallet.career.data.run.get("tier",0)
    if wallet.has_method("practice"):
        wallet.practice()
    hero.debug_god_mode = true
    seed(2306)
    for base in ["tornado","beer","razorpick","ampwave","bomb_banger","resonance_pedal","iron_will","shred_drive","power_chord","tome"]:
        hero.run_editor.set_rank(hero,base,5 if base in ["resonance_pedal","iron_will","shred_drive","power_chord"] else 4)
    if evolved:
        for id in [8,4,15,17,10]:
            hero.ascensions.ascend(id)
    report["stage"] = current_scene.scene_file_path
    report["character"] = root.get_node("Global").selected_character
    report["loadout"] = hero.collected_upgrades.duplicate()
    report["active"] = hero.ascensions.active.duplicate()
    report.status = hero.run_editor.jump(self,1080)
    flush()

func _process(_delta):
    if not is_instance_valid(hero):
        if report.has("stage"):
            return true
        if paused:
            return false
        spawner = get_first_node_in_group("enemy_spawner")
        if is_instance_valid(spawner) and spawner.time>=1:
            hero = get_first_node_in_group("player")
            if is_instance_valid(hero):
                setup()
        return false
    if not is_instance_valid(spawner) or spawner.time<1080:
        return false
    var now := Time.get_ticks_usec()
    if resume_at==0 and spawner.time>=1100 and not paused:
        hero._toggle_pause_menu()
        resume_at = now+5000000
    elif resume_at>0 and now>=resume_at:
        hero._on_pause_resume()
        resume_at = -1
    var label := "combat"
    if spawner.boss_spawned:
        label = "boss"
    if paused:
        label = "pause" if resume_at>0 else "other_menu"
    if hero.deathPanel and hero.deathPanel.visible:
        report.status = "results reached"
        flush()
        return true
    if not samples.has(label):
        samples[label] = []
        report.phases[label] = {"peak_attacks":0,"peak_enemies":0,"peak_static_bytes":0}
    if previous:
        samples[label].append(now-previous)
    previous = now
    var row = report.phases[label]
    row.peak_attacks = maxi(row.peak_attacks,hero.shot_budget.live.size())
    row.peak_enemies = maxi(row.peak_enemies,get_node_count_in_group("enemy"))
    row.peak_static_bytes = maxi(row.peak_static_bytes,OS.get_static_memory_usage())
    report.status = "sampling at %d" % spawner.time
    if now-last_flush>10000000:
        flush()
        last_flush=now
    return false

func flush():
    for k in samples:
        var a = samples[k].duplicate()
        if a.is_empty():
            continue
        a.sort()
        var row = report.phases[k]
        row.frames = a.size()
        row.median_ms = a[ceili(a.size()*0.5)-1]/1000.0
        row.p95_ms = a[ceili(a.size()*0.95)-1]/1000.0
    var f := FileAccess.open(output,FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(report,"  "))
        f.close()

func _finalize():
    if not report.is_empty():
        flush()
