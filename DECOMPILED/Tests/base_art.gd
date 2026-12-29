extends SceneTree

const FX = preload("res://Utility/base_fx.gd")

func _initialize() -> void:
    verify.call_deferred()

func verify() -> void:
    var seen := {}
    for table in [root.get_node("UpgradeDb").UPGRADES, root.get_node("Global").META_UPGRADES]:
        for row in table.values():
            seen[row.icon] = true
    seen["res://Textures/Metal/Base/freeze.png"] = true
    for path in seen:
        var texture := load(path) as Texture2D
        if texture == null or texture.get_size() != Vector2(64,64):
            push_error("Missing icon " + path)
            quit(1)
            return
    for key in FX.STYLES:
        var packed := load("res://Player/Attack/" + key + ".tscn") as PackedScene
        if not packed:
            quit(1)
            return
        var attack := packed.instantiate() as Node2D
        if not attack or not attack.get_script() or not attack.get_script().can_instantiate():
            quit(1)
            return
        var count := attack.get_child_count()
        FX.attach(attack, key)
        if attack.get_child_count() != count + 1:
            push_error("Sprite mismatch in " + key)
            quit(1)
            return
        # Exercise art and impact transitions without starting combat or audio.
        attack.set_script(null)
        var display := DisplayHost.new()
        var fx := attack.get_child(-1)
        var source = fx.source
        for node in [source, fx.circle, fx]:
            if node:
                node.owner = null
                node.reparent(display, false)
        attack.free()
        root.add_child(display)
        for i in 7:
            display.position.x += 2
            fx._process(0.04)
        display.has_exploded = true
        display.is_broken = true
        if key == "bone_smash":
            source.visible = false
        fx._process(0.04)
        if key in ["bone_smash", "bomb_banger"] and source.self_modulate.a != 1.0:
            quit(1)
            return
        if key == "beer" and source.self_modulate.a != 0.0:
            quit(1)
            return
        display.queue_free()
    await process_frame
    print("BASE_ART_PASS icons=", seen.size(), " effects=", FX.STYLES.size())
    quit()

class DisplayHost extends Node2D:
    var has_exploded := false
    var is_broken := false
