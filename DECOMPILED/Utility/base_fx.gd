extends Node2D
## Cosmetic child only. Retain the original sprites for state, animation signals
## and size calculations. Draw in attack space so upgrades scale the art too.
const STYLES = {
    # sprite, texture, local width, accent
    "ice_spear": ["Sprite2D", "icespear", 24, "65deff"],
    "bomb_banger": ["AnimatedSprite2D", "", 0, "ff9829"],
    "bone_smash": ["BoneSprite", "bone_smash", 51, "ffe4b8"],
    "javelin": ["Sprite2D", "javelin", 34, "fa3146"],
    "tornado": ["Sprite2D", "tornado", 36, "ff7320"],
    "metal_spike": ["Sprite2D", "metalSpike", 28, "c2ccff"],
    "mosh_projectile": ["Sprite2D", "mosh", 46, "ff40ca"],
    "pentagram": ["AnimatedSprite2D", "pentagram", 0, "fc2740"],
    "ice_spikes": ["Sprite2D", "iceSpikes", 0, "61eaff"],
    "beer": ["Sprite2D", "beer", 36, "bcff39"],
    "galdr_zone": ["Sprite2D", "galdr", 0, "87fbc8"],
    "rune_axe": ["Sprite2D", "runeaxe", 36, "ffc043"],
    "treble": ["Sprite2D", "treble", 19, "ffdb42"],
    "bass": ["Sprite2D", "bass", 19, "488bff"],
    "amp_wave": ["AmpSprite", "ampwave", 39, "ffd151"],
    "corpse_rain": ["HeadSprite", "corpse_rain", 28, "96ec36"],
    "rebellion": ["Megaphone", "rebellion", 34, "ff3c46"],
}

var key: String
var source: Node2D
var icon: Texture2D
var accent: Color
var width: float
var clock := 0.0
var sample := 0.0
var history := PackedVector2Array()
var impact := -1.0
var circle: CollisionShape2D

static func attach(host: Node2D, kind: String) -> void:
    var style: Array = STYLES[kind]
    var sprite_name: String = style[0]
    var art: String = style[1]
    if kind == "corpse_rain":
        var part: String = host.get("sprite_type")
        if part not in ["head", "arm", "foot", "torso", "hand"]:
            part = "head"
        sprite_name = part.capitalize() + "Sprite"
        art = "corpse_rain" if part == "head" else "corpse_" + part
    var original := host.get_node_or_null(sprite_name) as Node2D
    if not original:
        return
    var fx := new()
    fx.key = kind
    fx.source = original
    fx.width = style[2]
    fx.accent = Color(style[3])
    if not art.is_empty():
        fx.icon = load("res://Textures/Metal/Base/" + art + ".png")
        if not fx.icon:
            fx.free()
            return
    fx.circle = host.get_node_or_null("CollisionShape2D")
    fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    fx.z_index = original.z_index
    host.add_child(fx)
    # Bomb Banger uses the scene's animated metalhead and explosion throughout.
    if fx.icon:
        original.self_modulate.a = 0.0

func _process(delta: float) -> void:
    clock += delta
    sample -= delta
    if sample > 0.0:
        return
    sample = 1.0 / 40.0
    if (key == "bomb_banger" and get_parent().has_exploded) or (key == "beer" and get_parent().is_broken) or (key == "bone_smash" and not source.visible):
        source.self_modulate.a = 1.0
        if impact < 0:
            impact = clock
    if key == "bomb_banger" and impact < 0:
        return
    if key == "corpse_rain" and circle and circle.shape is CircleShape2D:
        width = 2.8 * circle.shape.radius
    if width > 0 and impact < 0:
        history.append(source.global_position)
        if history.size() > 6:
            history.remove_at(0)
    queue_redraw()

func stamp(at: Vector2, size: float, angle := 0.0, opacity := 1.0) -> void:
    draw_set_transform(at, angle)
    draw_texture_rect(icon, Rect2(Vector2.ONE * (-size * 0.5), Vector2.ONE * size), false, Color(Color.WHITE, opacity))
    draw_set_transform(Vector2.ZERO)

func _draw() -> void:
    if not is_instance_valid(source):
        return
    var p := source.position
    if impact >= 0:
        var t := (clock - impact) / 0.28
        if t < 1.0:
            if circle:
                p = circle.position
            var reach := 19.0
            if circle and circle.shape is CircleShape2D:
                reach = circle.shape.radius * absf(circle.scale.x)
            for i in 12:
                var d := Vector2.from_angle(i * TAU / 12.0)
                draw_line(p + d * reach * t, p + d * reach * (0.35 + 0.7*t), Color(accent, 1.0-t), 2.0)
        return
    if not icon:
        return
    if width == 0:
        if circle and circle.shape is CircleShape2D:
            field(circle.position, circle.shape.radius)
        return
    var pulse := sin(clock * 10.0)
    for i in range(1, history.size()):
        var a := to_local(history[i-1])
        var b := to_local(history[i])
        if a.distance_squared_to(b) > 1600 or a.is_equal_approx(b):
            continue
        if key == "ice_spear":
            a += Vector2.from_angle(i * 2.4 + clock * 17) * 2.5
        draw_line(a, b, Color(accent, 0.13*i), 0.8*i)
        if i % 2:
            draw_rect(Rect2(a + Vector2(2*i, pulse*3), Vector2(2,2)), accent)
    if not source.visible:
        return
    var angle := source.rotation
    match key:
        "ice_spear": angle = -PI/2
        "tornado":
            angle = 0.0
            if history.size() > 1 and history[-1].x < history[0].x:
                draw_set_transform(p, 0, Vector2(-1,1))
                draw_texture_rect(icon, Rect2(-18,-18,36,36), false)
                return
        "amp_wave", "rebellion", "treble", "bass":
            var radius := width * (0.55 + fmod(clock * 1.8, 1.0))
            for side in [0.0, PI]:
                draw_arc(p, radius, side-0.65, side+0.65, 9, Color(accent, 0.8 - fmod(clock*1.8,1.0)*0.75), 1.6)
    stamp(p, width, angle)

func field(p: Vector2, radius: float) -> void:
    var count := 5 if key == "pentagram" else 6
    var phase := clock * 0.44
    draw_arc(p, radius, 0, TAU, 48, Color(accent, 0.56), 1.5)
    for i in count:
        var a := i * TAU / count + phase
        var tip := p + Vector2.from_angle(a) * radius
        draw_arc(p, radius * 0.93, a-0.14, a+0.14, 5, accent, 2.0)
        if key == "ice_spikes":
            stamp(p.lerp(tip, 0.63), radius * (0.54 + 0.12*sin(clock*6+i)), a+PI/2)
        else:
            draw_circle(tip, 1.8, Color.WHITE)
    if key == "pentagram":
        stamp(p, radius * 2.12, phase, 0.56)
    else:
        stamp(p, radius * (1.05 + 0.08*sin(clock*5)), 0, 0.86)
