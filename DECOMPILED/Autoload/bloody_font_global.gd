extends Node


@export var font_path: String = "res://Font/metal lord.otf"
@export var heading_color: Color = Color(0.9, 0.18, 0.12, 1)
@export var minor_color: Color = Color(0.86, 0.86, 0.9, 1)
@export var outline_shadow_color: Color = Color(0.05, 0.03, 0.03, 1)
@export var heading_name_patterns: Array = ["title", "menu", "header", "name", "viking", "level", "boss", "stage"]
@export var minor_name_patterns: Array = ["gold", "timer", "count", "score", "desc", "description", "xp", "level", "upgrade", "health"]

@export var pulse_enabled: bool = true
@export var pulse_rate: float = 0.12
@export var pulse_scale: float = 0.09
@export var heading_pulse_color: Color = Color(1, 0.45, 0.1, 0.95)
@export var minor_pulse_color: Color = Color(1, 0.18, 0.18, 0.9)

@export var outline_distance: int = 2
@export var outline_highlight: Color = Color(0.9, 0.8, 0.75, 0.18)
@export var drop_shadow_offset: Vector2 = Vector2(1, 2)
@export var drop_shadow_color: Color = Color(0, 0, 0, 0.6)
@export var heading_font_size: int = 20
@export var minor_font_size: int = 12
@export var apply_to_buttons: bool = true
@export var apply_to_richtext: bool = true
@export var excluded_node_name_prefixes: Array = ["__bloody_", "shadow"]

@onready var bloody_font = null
@onready var soft_circle = load("res://Textures/Items/Weapons/soft_circle.png")

func _ready() -> void :

    if Engine.is_editor_hint():
        return

    randomize()

    bloody_font = load(font_path)

    _apply_to_tree()
    get_tree().connect("node_added", Callable(self, "_on_node_added"))

func _on_node_added(node: Node) -> void :
    if node is Control:
        _apply_to_control(node)

func _apply_to_tree() -> void :
    var root = get_tree().get_root()
    _apply_recursive(root)

func _apply_recursive(node: Node) -> void :
    for child in node.get_children():
        if child is Control:
            _apply_to_control(child)
        _apply_recursive(child)

func _is_heading(ctrl: Control) -> bool:
    var lname = str(ctrl.name).to_lower()
    for p in heading_name_patterns:
        if lname.find(str(p).to_lower()) != -1:
            return true
    for p in minor_name_patterns:
        if lname.find(str(p).to_lower()) != -1:
            return false
    return false


func _apply_to_control(ctrl: Control) -> void :

    if not bloody_font:
        return

    if ctrl.has_meta("__bloody_applied"):
        return

    if ctrl.get_parent() and str(ctrl.get_parent().name).begins_with("__bloody_outline"):
        return

    for p in excluded_node_name_prefixes:
        if str(ctrl.name).begins_with(str(p)):
            return

    if ctrl.has_method("add_theme_font_override"):
        ctrl.add_theme_font_override("font", bloody_font)
    var use_heading = _is_heading(ctrl)
    var color_to_use = heading_color if use_heading else minor_color
    if ctrl.has_method("add_theme_color_override"):
        ctrl.add_theme_color_override("font_color", color_to_use)


    if ctrl.has_method("add_theme_constant_override"):
        ctrl.add_theme_constant_override("outline_size", 5)
    if ctrl.has_method("add_theme_color_override"):
        ctrl.add_theme_color_override("font_outline_color", Color(0.537255, 0, 0, 1))
        ctrl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))

    if ctrl.has_method("add_theme_font_size_override"):
        if use_heading:
            ctrl.add_theme_font_size_override("font_size", heading_font_size)
        else:
            ctrl.add_theme_font_size_override("font_size", minor_font_size)


    if ctrl.has_signal("text_changed"):
        if not ctrl.is_connected("text_changed", Callable(self, "_on_control_text_changed")):
            ctrl.connect("text_changed", Callable(self, "_on_control_text_changed").bind(ctrl))
    else:
        if not ctrl.has_node("__bloody_text_watcher") and ctrl is Label:
            var tw = Timer.new()
            tw.name = "__bloody_text_watcher"
            tw.one_shot = false
            tw.wait_time = 0.12
            ctrl.call_deferred("add_child", tw)
            tw.connect("timeout", Callable(self, "_on_control_text_changed").bind(ctrl))
            tw.call_deferred("start")


    var wants_pulse = (ctrl is Label) or (apply_to_buttons and ctrl is Button)
    if wants_pulse and pulse_enabled:
        if not ctrl.has_node("__bloody_pulse_timer"):
            var t = Timer.new()
            t.name = "__bloody_pulse_timer"
            t.one_shot = false
            t.wait_time = pulse_rate
            ctrl.call_deferred("add_child", t)
            t.connect("timeout", Callable(self, "_spawn_pulse").bind(ctrl))
            t.call_deferred("start")

            var particles_name = "__bloody_particles"
            if not ctrl.has_node(particles_name):
                var container = Node2D.new()
                container.name = particles_name
                ctrl.call_deferred("add_child", container)
                var owner_node2 = ctrl.get_owner()
                if owner_node2 and owner_node2.is_inside_tree():
                    container.call_deferred("set_owner", owner_node2)


    ctrl.set_meta("__bloody_applied", true)

func _on_control_text_changed(label: Control) -> void :
    var outline_name = "__bloody_outline"
    if label.has_node(outline_name):
        var outline = label.get_node(outline_name) as Node
        for child in outline.get_children():
            if child is Label:
                child.text = label.text

func _spawn_pulse(label: Control) -> void :

    if not label.is_inside_tree():
        return
    if not (label is Label):
        return

    var particles_name = "__bloody_particles"
    if not label.has_node(particles_name):
        return
    var container = label.get_node(particles_name)

    var w = 64
    var h = 16
    if label.has_method("get_size"):
        var sz = label.get_size()
        w = int(max(sz.x, 64))
        h = int(max(sz.y, 16))
    else:
        var ms = label.get_minimum_size()
        w = int(ms.x) if ms.x > 0 else 64
        h = int(ms.y) if ms.y > 0 else 16


    var local_pos = Vector2(randi_range(0, w), randi_range(0, h))
    var s = Sprite2D.new()
    s.texture = soft_circle
    s.scale = Vector2(pulse_scale, pulse_scale)
    var use_heading = _is_heading(label)
    s.modulate = heading_pulse_color if use_heading else minor_pulse_color

    s.position = local_pos
    container.add_child(s)
    var tw = create_tween()
    tw.tween_property(s, "scale", Vector2(pulse_scale * 6, pulse_scale * 6), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tw.tween_property(s, "modulate:a", 0.0, 0.45)
    tw.tween_callback(Callable(s, "queue_free"))
    if s.is_inside_tree():
        tw.play()


func randi_range(a: int, b: int) -> int:
    return int(floor(randf() * (b - a + 1))) + a
