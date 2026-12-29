extends CanvasLayer

const AMOUNT := 10000
var grant := Button.new()
var balance := Label.new()

func _ready() -> void:
    name = "DebugGold"
    layer = 101
    process_mode = Node.PROCESS_MODE_ALWAYS
    var bar := HBoxContainer.new()
    bar.position = Vector2(6, 3)
    bar.add_theme_constant_override("separation", 9)
    add_child(bar)
    grant.text = "[G]  +10,000 GOLD"
    grant.focus_mode = Control.FOCUS_NONE
    grant.add_theme_font_size_override("font_size", 12)
    grant.add_theme_color_override("font_color", Color("ffcf60"))
    grant.pressed.connect(_credit)
    bar.add_child(grant)
    balance.add_theme_font_size_override("font_size", 13)
    balance.add_theme_constant_override("outline_size", 5)
    balance.add_theme_color_override("font_outline_color", Color.BLACK)
    balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bar.add_child(balance)
    Global.gold_changed.connect(_refresh)
    _refresh(Global.gold)

func _refresh(amount: int) -> void:
    balance.text = "Gold  %d" % amount

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
            return
        if event.keycode == KEY_G or event.physical_keycode == KEY_G or event.unicode in [71,103]:
            get_viewport().set_input_as_handled()
            _credit()

func _credit() -> void:
    if not OS.is_debug_build():
        return
    Global.add_gold(AMOUNT)
    var file := FileAccess.open(Global.SAVE_PATH, FileAccess.READ)
    var data = JSON.parse_string(file.get_as_text()) if file else null
    if data is Dictionary and int(data.get("gold",-1)) == Global.gold:
        balance.text = "Gold  %d   /   Saved" % Global.gold
    else:
        balance.text = "Gold  %d   /   SAVE FAILED" % Global.gold
