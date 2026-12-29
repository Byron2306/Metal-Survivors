extends Control

const DB = preload("res://Utility/upgrade_db.gd")
var player
var god: CheckButton
var status: Label
var list: VBoxContainer
var scroll: ScrollContainer
var rows := {}
var tabs := {}
var kind := "weapon"
var old_mouse: int

func button(parent: Control, title: String, action: Callable, width := 0) -> Button:
    var b := Button.new()
    b.text = title
    b.custom_minimum_size = Vector2(width,26)
    b.pressed.connect(action)
    parent.add_child(b)
    return b

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_WHEN_PAUSED
    hide()
    z_index = 500
    theme = Theme.new()
    theme.default_font_size = 13
    var bg := ColorRect.new()
    bg.color = Color("0e0c15fa")
    add_child(bg)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var box := VBoxContainer.new()
    add_child(box)
    box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,12)
    var head := HBoxContainer.new()
    box.add_child(head)
    var label := Label.new()
    label.text = "BACKSTAGE   /   RUN EDITOR"
    label.modulate = Color("ffbd57")
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head.add_child(label)
    god = CheckButton.new()
    god.text = "God mode"
    god.toggled.connect(func(on): player.debug_god_mode = on)
    head.add_child(god)
    button(head,"Resume   [F3]",close)
    var bar := HBoxContainer.new()
    box.add_child(bar)
    tabs.weapon = button(bar,"Weapons",switch.bind("weapon"),105)
    tabs.upgrade = button(bar,"Power-ups",switch.bind("upgrade"),105)
    button(bar,"Boss -10s",jump,98)
    button(bar,"Phase 2",phase.bind(2))
    button(bar,"Phase 3",phase.bind(3))
    button(bar,"Chest",chest)
    scroll = ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    box.add_child(scroll)
    list = VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    status = Label.new()
    status.clip_text = true
    box.add_child(status)

func set_player(p) -> void:
    player = p

func open() -> void:
    old_mouse = Input.mouse_mode
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    god.set_pressed_no_signal(player.debug_god_mode)
    show()
    switch(kind)

func close() -> void:
    hide()
    Input.mouse_mode = old_mouse
    get_tree().paused = false

func _input(event: InputEvent) -> void:
    if visible and (event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_F3 and event.pressed and not event.echo)):
        get_viewport().set_input_as_handled()
        close()

func switch(category: String) -> void:
    kind = category
    for id in tabs:
        tabs[id].disabled = id == kind
    for child in list.get_children():
        list.remove_child(child)
        child.queue_free()
    rows.clear()
    for id in DB.UPGRADES:
        var entry: Dictionary = DB.UPGRADES[id]
        if entry.type != kind or not id.ends_with("1"):
            continue
        var base: String = player._base_name(id)
        var line := HBoxContainer.new()
        list.add_child(line)
        var icon := TextureRect.new()
        icon.custom_minimum_size = Vector2(26,26)
        icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.texture = load(entry.icon)
        line.add_child(icon)
        var label := Label.new()
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.clip_text = true
        label.text = entry.displayname
        line.add_child(label)
        if player.ascensions.spent.has(base):
            label.text += "    /    EVOLVED"
            continue
        rows[base] = []
        var n := 0
        while n == 0 or DB.UPGRADES.has(base+str(n)):
            var b := button(line, "Off" if n == 0 else str(n), edit.bind(base,n),40)
            b.toggle_mode = true
            b.tooltip_text = "Remove" if n == 0 else DB.UPGRADES[base+str(n)].details
            rows[base].append(b)
            n += 1
    scroll.scroll_vertical = 0
    refresh()
    status.text = "Choose a rank to equip. Off frees a slot. Changes apply immediately."

func refresh() -> void:
    for base in rows:
        var selected: int = player.run_editor.rank_of(player,base)
        for n in rows[base].size():
            var b: Button = rows[base][n]
            b.set_pressed_no_signal(n == selected)
            b.modulate = Color("ffbd57") if n == selected and n > 0 else Color.WHITE

func edit(base: String, rank: int) -> void:
    status.text = player.run_editor.set_rank(player,base,rank)
    refresh()

func jump() -> void:
    status.text = player.run_editor.jump(get_tree())

func chest() -> void:
    player.cases.drop(player.global_position)
    status.text = "Chest dropped at your feet. Resume to open."

func phase(which: int) -> void:
    var method := "_enter_phase%d" % which
    for enemy in get_tree().get_nodes_in_group("enemy"):
        if enemy.has_method(method):
            enemy.call(method)
            status.text = "Requested phase %d" % which
            return
    status.text = "No matching boss in play"
