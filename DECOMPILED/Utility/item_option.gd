extends Panel

@onready var lblName: Label          = get_node_or_null("HBox/TextPadding/TextVBox/lbl_name")
@onready var lblDescription: Label   = get_node_or_null("HBox/TextPadding/TextVBox/lbl_description")
@onready var lblLevel: Label         = get_node_or_null("HBox/lbl_level")
@onready var itemIcon: TextureRect   = get_node_or_null("HBox/IconBg/ItemIcon")
@onready var player                  = get_tree().get_first_node_in_group("player")

var name_pulse_tween: Tween
var mouse_over: bool = false
var item: String = ""

signal selected_upgrade(upgrade)

func _ready():
    connect("selected_upgrade", Callable(player, "upgrade_character"))
    _populate()
    _start_name_pulse()

    # Allow gamepad / keyboard focus so ui_accept (A button) selects the card
    focus_mode = Control.FOCUS_ALL
    focus_entered.connect(_on_focus_entered)
    focus_exited.connect(_on_focus_exited)

func set_item_value(v):
    item = str(v)
    _populate()

func _populate():
    if item == "" or not UpgradeDb.UPGRADES.has(item):
        return

    var meta: Dictionary = UpgradeDb.UPGRADES[item]
    if meta.get("type")=="weapon":
        for row in preload("res://Ascension/catalog.gd").ROWS:
            if item.left(-1)==row[0]:
                var passive = UpgradeDb.UPGRADES[row[1]]
                tooltip_text = "%s + %s (both max) → %s" % [meta.displayname, passive.displayname, row[2]]
                break
    if lblName:
        lblName.text = str(meta.get("displayname", ""))
    if lblDescription:
        lblDescription.text = str(meta.get("details", ""))
    if lblLevel:
        lblLevel.text = str(meta.get("level", ""))

    if itemIcon:
        var icon_path = meta.get("icon", meta.get("texture", null))
        if icon_path:
            if typeof(icon_path) == TYPE_STRING:
                var tex = load(icon_path)
                if tex:
                    itemIcon.texture = tex
            elif typeof(icon_path) == TYPE_OBJECT:
                itemIcon.texture = icon_path

        itemIcon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

func _start_name_pulse():
    if not lblName:
        return
    if name_pulse_tween:
        name_pulse_tween.kill()
    lblName.scale = Vector2.ONE
    lblName.modulate = Color(1, 1, 0, 1)
    name_pulse_tween = create_tween().set_loops()
    name_pulse_tween.tween_property(lblName, "scale", Vector2(1.06, 1.06), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    name_pulse_tween.tween_property(lblName, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    name_pulse_tween.tween_property(lblName, "modulate", Color(1, 1, 0.25, 1), 0.45)
    name_pulse_tween.tween_property(lblName, "modulate", Color(1, 1, 0, 1), 0.45)

# --- Focus visuals: scale up the card when a gamepad/keyboard navigates to it
func _on_focus_entered() -> void:
    var t := create_tween()
    t.tween_property(self, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    # Bright border hint: add a StyleBoxFlat modulate briefly
    modulate = Color(1.15, 1.15, 1.0, 1.0)

func _on_focus_exited() -> void:
    var t := create_tween()
    t.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    modulate = Color(1.0, 1.0, 1.0, 1.0)

# --- Input: mouse click OR ui_accept (A button / Enter / Space)
func _gui_input(event: InputEvent) -> void:
    if event.is_action_pressed("click") or event.is_action_pressed("ui_accept"):
        accept_event()
        emit_signal("selected_upgrade", item)

# Legacy mouse-click path kept for compatibility
func _input(event):
    if event.is_action_pressed("click") and mouse_over:
        emit_signal("selected_upgrade", item)

func _on_mouse_entered():
    mouse_over = true
    grab_focus()  # Mouse hover also sets controller focus

func _on_mouse_exited():
    mouse_over = false
