extends CanvasLayer

var hero
var button := Button.new()

func _ready() -> void:
    hero = get_parent()
    layer = 102
    process_mode = Node.PROCESS_MODE_ALWAYS
    button.name = "OpenEditor"
    button.text = "EDITOR   [F3 / I]"
    button.tooltip_text = "Edit loadout, God mode, chests and boss clock"
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", 12)
    button.add_theme_color_override("font_color", Color("ffcf60"))
    button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    button.offset_left = -118
    button.offset_right = -6
    button.offset_top = -32
    button.offset_bottom = -6
    button.pressed.connect(hero._show_debug_menu)
    add_child(button)

func _process(_delta: float) -> void:
    button.visible = get_tree().get_meta("show_road_notes",false) and not get_tree().paused and hero.hp > 0 and not hero.cases.opened

func _input(event: InputEvent) -> void:
    var opened: bool = is_instance_valid(hero.debug_menu) and hero.debug_menu.visible
    var cancel := event.is_action_pressed("ui_cancel")
    var shortcut := false
    if event is InputEventKey and event.pressed and not event.echo:
        if not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
            if event.keycode==KEY_F2:
                get_tree().set_meta("show_road_notes",not get_tree().get_meta("show_road_notes",false))
            cancel = cancel or event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE
            shortcut = event.keycode in [KEY_F3, KEY_I] or event.physical_keycode in [KEY_F3, KEY_I] or event.unicode in [73,105]
    if opened and (shortcut or cancel):
        get_viewport().set_input_as_handled()
        hero.debug_menu.close()
    elif shortcut and not get_tree().paused and not hero.cases.opened and hero.hp > 0:
        get_viewport().set_input_as_handled()
        hero._show_debug_menu()
