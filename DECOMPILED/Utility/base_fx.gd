extends Node2D
const Voltage=preload("res://Utility/voltage.gd")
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
    "rune_axe": ["Sprite2D", "runeaxe", 64, "ffc043"],
    "treble": ["Sprite2D", "treble", 19, "ffdb42"],
    "bass": ["Sprite2D", "bass", 19, "488bff"],
    "amp_wave": ["AmpSprite", "ampwave", 39, "ffd151"],
    "corpse_rain": ["HeadSprite", "corpse_rain", 28, "96ec36"],
    "rebellion": ["Megaphone", "rebellion", 34, "ff3c46"],
}

# Large combat effects have separate textures. The inventory keeps 64px icons.
const FIELDS = {
    "pentagram": preload("res://Textures/Metal/Effects/pentagram.png"),
    "iceSpikes": preload("res://Textures/Metal/Effects/iceSpikes.png"),
    "galdr": preload("res://Textures/Metal/Effects/galdr.png"),
    "fehu": preload("res://Textures/Metal/Effects/fehu.png"),
    "mannaz": preload("res://Textures/Metal/Effects/mannaz.png"),
    "othala": preload("res://Textures/Metal/Effects/othala.png"),
}
const SHATTER = preload("res://Textures/Metal/Base/broken_beer.png")
const BONES = preload("res://Textures/Metal/Effects/bone_burst.png")
const REBEL = preload("res://Textures/Metal/Effects/anarchy.png")
var wave: AnimatedSprite2D
var key: String
var source: Node2D
var icon: Texture2D
var accent: Color
var width: float
var clock := 0.0
var pressure: RefCounted
var reduced := false
var sample := 0.0
var history := PackedVector2Array()
var impact := -1.0
var circle: CollisionShape2D

static func attach(host: Node2D, kind: String) -> void:
    # Placed attacks can outlive their emitter. Index only those meant to
    # disappear on evolution, leaving unrelated projectiles in flight.
    if kind in ["galdr_zone","ice_spikes","bomb_banger","rebellion","tornado"]:
        var owner_node := host.get_tree().get_first_node_in_group("player") if host.is_inside_tree() else null
        if owner_node:
            host.add_to_group("placed_" + kind + "_" + str(owner_node.get_instance_id()))
    var style: Array = STYLES[kind]
    var sprite_name: String = style[0]
    var art: String = style[1]
    if kind == "galdr_zone" and host.get("rune_name") in ["fehu","mannaz","othala"]:
        art = host.get("rune_name")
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
    if host.is_inside_tree():
        var hero := host.get_tree().get_first_node_in_group("player")
        if hero and "shot_budget" in hero:
            fx.pressure = hero.shot_budget
    fx.key = kind
    fx.source = original
    fx.width = style[2]
    fx.accent = Color(style[3])
    if kind == "galdr_zone":
        fx.accent = host.get("rune_aura_color")
    if kind == "rebellion":
        # The original texture size limits charm growth. Leave its geometry intact.
        var old := host.get_node("Anarchy") as Sprite2D
        var badge := Sprite2D.new()
        badge.texture = REBEL
        badge.scale = old.texture.get_size() / REBEL.get_size()
        badge.self_modulate.a = 0.65
        badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        old.add_child(badge)
        old.self_modulate.a = 0.0
    if kind == "amp_wave":
        fx.wave = host.get_node("AmpWaveSprite")
        fx.wave.self_modulate.a = 0.0
        fx.circle = host.get_node("Area2D/CollisionShape2D")
    if FIELDS.has(art):
        fx.icon = FIELDS[art]
    elif not art.is_empty():
        fx.icon = load("res://Textures/Metal/Base/" + art + ".png")
        if not fx.icon:
            fx.free()
            return
    if not fx.circle:
        fx.circle = host.get_node_or_null("CollisionShape2D")
    if kind == "rune_axe" and original is Sprite2D and original.texture:
        # Match the original scaled long edge before the parent applies spell size.
        var extent: Vector2 = original.get_rect().size * original.scale.abs()
        fx.width = maxf(fx.width, extent[extent.max_axis_index()])
    fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if FIELDS.has(art) or kind in ["bone_smash", "rune_axe"] else CanvasItem.TEXTURE_FILTER_NEAREST
    fx.z_index = original.z_index
    if kind=="ice_spear":
        host.modulate=Color.WHITE
        fx.z_index=8
    host.add_child(fx)
    # Bomb Banger uses the scene's animated metalhead and explosion throughout.
    if fx.icon:
        original.self_modulate.a = 0.0

func _process(delta: float) -> void:
    clock += delta
    # Rotate fields on every display frame. Keep projectile history sampled.
    reduced = pressure != null and pressure.live.size() >= 40
    if width == 0 and icon and not reduced:
        queue_redraw()
        return
    sample -= delta
    if sample > 0.0:
        return
    sample = 1.0 / (24.0 if reduced else 40.0)
    if (key == "bomb_banger" and get_parent().has_exploded) or (key == "beer" and get_parent().is_broken) or (key == "bone_smash" and not source.visible):
        if key != "beer":
            source.self_modulate.a = 1.0
        if impact < 0:
            impact = clock
    if key == "bomb_banger" and impact < 0:
        return
    if key == "corpse_rain" and circle and circle.shape is CircleShape2D:
        width = 2.8 * circle.shape.radius
    if width > 0 and impact < 0:
        history.append(circle.global_position if key == "rune_axe" and circle else source.global_position)
        while history.size() > (3 if reduced else 6):
            history.remove_at(0)
    queue_redraw()

func stamp(at: Vector2, size: float, angle := 0.0, opacity := 1.0) -> void:
    draw_set_transform(at, angle)
    draw_texture_rect(icon, Rect2(Vector2.ONE * (-size * 0.5), Vector2.ONE * size), false, Color(Color.WHITE, opacity))
    draw_set_transform(Vector2.ZERO)

func _draw() -> void:
    if not is_instance_valid(source):
        return
    var p := circle.position if key == "rune_axe" and circle else source.position
    if key=="ice_spear":
        # Spears face travel angle + 135 degrees. Keep the hot tip over the collider.
        var forward=Vector2.from_angle(-3.0*PI/4.0)
        var tail=p-forward*(27+3*sin(clock*29))
        Voltage.bolt(self,tail,p+forward*6,accent,clock+float(get_instance_id()%101)*0.03,true,reduced)
        return
    if impact >= 0:
        var t := (clock - impact) / 0.28
        if key == "beer":
            draw_texture_rect(SHATTER, Rect2(p-Vector2(18,18),Vector2(36,36)),false)
        if key == "bone_smash" and circle and circle.shape is CircleShape2D:
            var life := clampf((clock-impact)/0.84,0.0,1.0)
            var span: Vector2 = Vector2.ONE * circle.shape.radius * (0.8 + 1.7*sqrt(life))
            draw_texture_rect(BONES, Rect2(circle.position-span/2,span),false,Color(Color.WHITE,1.0-life))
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
        draw_line(a, b, Color(accent, 0.13*i), 0.8*i)
        if i % 2:
            draw_rect(Rect2(a + Vector2(2*i, pulse*3), Vector2(2,2)), accent)
    if not source.visible:
        return
    var angle := source.rotation
    match key:
        "tornado":
            angle = 0.0
            if history.size() > 1 and history[-1].x < history[0].x:
                draw_set_transform(p, 0, Vector2(-1,1))
                draw_texture_rect(icon, Rect2(-18,-18,36,36), false)
                return
        "amp_wave":
            if is_instance_valid(wave) and wave.visible and circle and circle.shape is CircleShape2D:
                # Three spreading sound fronts driven by the scene's original 42-frame timer.
                for n in (2 if reduced else 3):
                    var u := fposmod((wave.frame + n*7)/21.0,1.0)
                    var r := lerpf(17.0,circle.shape.radius,u)
                    var tint := Color(accent if n == 1 else Color("68dfff"),0.72*(1.0-u))
                    for j in 8:
                        var a := j*TAU/8 + u*0.32
                        draw_arc(wave.position,r,a,a+0.65,8 if reduced else 24,tint,2.0,true)
                        var tip := Vector2.from_angle(a)
                        draw_line(wave.position + tip*r, wave.position + tip*(r+4+3*sin(clock*14+j)),tint,2.0,true)
        "rebellion", "treble", "bass":
            var radius := width * (0.55 + fmod(clock * 1.8, 1.0))
            for side in [0.0, PI]:
                draw_arc(p, radius, side-0.65, side+0.65, 16, Color(accent, 0.8 - fmod(clock*1.8,1.0)*0.75), 1.6, true)
    stamp(p, width, angle)

func field(p: Vector2, radius: float) -> void:
    var count := 5 if key == "pentagram" else 6
    var phase := clock * 0.44
    draw_arc(p, radius, 0, TAU, 48 if reduced else 96, Color(accent, 0.56), 1.5, true)
    for i in count:
        var a := i * TAU / count + phase
        var tip := p + Vector2.from_angle(a) * radius
        draw_arc(p, radius * 0.93, a-0.14, a+0.14, 10, accent, 2.0, true)
        if key == "ice_spikes":
            stamp(p.lerp(tip, 0.63), radius * (0.54 + 0.12*sin(clock*6+i)), a+PI/2)
        else:
            draw_circle(tip, 1.8, Color.WHITE, true, -1.0, true)
    if key == "pentagram":
        stamp(p, radius * 2.12, phase, 0.56)
    else:
        stamp(p, radius * (1.05 + 0.08*sin(clock*5)), 0, 0.86)
