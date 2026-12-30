extends Control

const ENTRY_SCENE: = preload("res://TitleScreen/meta_upgrade_entry.tscn")
const MENU_SCENE: = "res://TitleScreen/menu.tscn"

@onready var upgrade_list: VBoxContainer = %UpgradeList

func _ready() -> void :
    if OS.is_debug_build():
        add_child(preload("res://Scripts/debug_gold.gd").new())
    if typeof(Global) != TYPE_NIL:
        var gold_cb = Callable(self, "_on_gold_changed")
        if not Global.gold_changed.is_connected(gold_cb):
            Global.gold_changed.connect(gold_cb)
        var meta_cb = Callable(self, "_on_meta_upgrades_changed")
        if not Global.meta_upgrades_changed.is_connected(meta_cb):
            Global.meta_upgrades_changed.connect(meta_cb)
    _refresh_entries()

func _refresh_entries() -> void :
    if upgrade_list == null:
        return
    
    # Store currently focused ID to restore it later
    var last_focused_id: String = ""
    var current_focus = get_viewport().gui_get_focus_owner()
    if current_focus and current_focus.get_parent() and current_focus.get_parent().get_parent() is HBoxContainer:
        var entry = current_focus.get_parent().get_parent()
        if entry.get("upgrade_id") != null:
            last_focused_id = entry.upgrade_id

    for child in upgrade_list.get_children():
        child.queue_free()
    
    var ids: = Global.META_UPGRADES.keys()
    ids.sort()
    
    var buttons: Array[Button] = []
    var focus_target: Button = null

    for id in ids:
        var row = ENTRY_SCENE.instantiate()
        upgrade_list.add_child(row)
        if row.has_method("set_data"):
            row.set_data(id, Global.META_UPGRADES[id], Global.get_meta_level(id), Global.gold)
        if row.has_signal("purchase_request"):
            row.purchase_request.connect(_on_purchase_request)
        
        var btn = row.get_node_or_null("CostColumn/BuyButton") as Button
        if btn:
            buttons.append(btn)
            if id == last_focused_id:
                focus_target = btn

    # Wire vertical focus neighbors for the buy buttons
    for i in range(buttons.size()):
        var btn = buttons[i]
        var up = buttons[i - 1] if i > 0 else buttons[buttons.size() - 1]
        var down = buttons[(i + 1) % buttons.size()]
        btn.focus_neighbor_top = up.get_path()
        btn.focus_neighbor_bottom = down.get_path()
        # Ensure focus mode
        btn.focus_mode = Control.FOCUS_ALL

    # Restore focus or grab first
    if focus_target:
        focus_target.grab_focus()
    elif buttons.size() > 0:
        buttons[0].grab_focus()

func _input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        _on_btn_back_click_end()

func _on_purchase_request(id: String) -> void :
    if Global.purchase_meta_upgrade(id):
        _refresh_entries()
        return
    _refresh_entries()

func _on_gold_changed(_new_amount: int) -> void :
    _refresh_entries()

func _on_meta_upgrades_changed() -> void :
    _refresh_entries()

func _on_btn_back_click_end() -> void :
    if Global.garage_page=="amp":
        Global.garage_page = ""
        Global.garage_focus = 3
        Global.return_home()
    else:
        get_tree().change_scene_to_file(MENU_SCENE)
