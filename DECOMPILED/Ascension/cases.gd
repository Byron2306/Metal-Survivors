extends CanvasLayer

const Book = preload("res://Ascension/catalog.gd")
var hero
var combat
var drops := []
var menu: Control
var current: Sprite2D
var opened := false
var buttons := []

func _ready():
    hero = get_parent()
    combat = hero.get_node("Ascensions")
    layer = 90
    process_mode = Node.PROCESS_MODE_ALWAYS

func drop(at: Vector2):
    var box := Sprite2D.new()
    box.texture = Book.icon(26)
    box.top_level = true
    box.z_index = 15
    box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    hero.add_child(box)
    box.global_position = at
    box.scale = Vector2.ONE * 0.48
    drops.append(box)
    combat.flash(26,at,48,Color.GOLD,0.6)

func _process(_delta):
    if get_tree().paused or opened or hero.hp <= 0:
        return
    for box in drops:
        var dist = hero.global_position.distance_to(box.global_position)
        box.offset.y = sin(Time.get_ticks_msec()*0.005)*4
        if dist > 38 and box.has_meta("later"):
            box.remove_meta("later")
        if dist <= 22 and not box.has_meta("later"):
            show_rewards(box)
            return

func show_rewards(box):
    if opened or get_tree().paused or not drops.has(box):
        return
    opened = true
    current = box
    get_tree().paused = true
    var choices = Book.eligible(hero.collected_upgrades,combat.active,combat.spent)
    menu = ColorRect.new()
    menu.color = Color(0.025,0.015,0.045,0.91)
    add_child(menu)
    menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var panel := VBoxContainer.new()
    menu.add_child(panel)
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
    panel.grow_vertical = Control.GROW_DIRECTION_BOTH
    panel.custom_minimum_size.x = 410
    var heading := Label.new()
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.text = "CHOOSE AN ASCENSION" if choices else "ROAD CASE  /  CHOOSE AN UPGRADE"
    heading.modulate = Color.GOLD
    heading.add_theme_font_size_override("font_size",20)
    panel.add_child(heading)
    if choices.is_empty():
        var hint := Label.new()
        hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        hint.add_theme_font_size_override("font_size",12)
        hint.text = "Max a weapon and its paired passive to evolve it."
        for row in Book.ROWS:
            if row[0]+"1" in hero.collected_upgrades and not combat.spent.has(row[0]):
                hint.text = "Max %s + %s for %s" % [UpgradeDb.UPGRADES[row[0]+"1"].displayname,UpgradeDb.UPGRADES[row[1]].displayname,row[2]]
                break
        panel.add_child(hint)
        var saved = hero.upgrade_options.duplicate()
        for i in 3:
            var key = hero.get_random_item()
            if key != null:
                choices.append(key)
        hero.upgrade_options.assign(saved)
        if choices.is_empty():
            choices.append("food")
    for id in choices:
        var button := Button.new()
        button.add_theme_font_size_override("font_size",13)
        button.custom_minimum_size.y = 34
        button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.expand_icon = true
        button.add_theme_constant_override("icon_max_width",30)
        if id is int:
            button.icon = Book.icon(id)
            if id >= 19:
                button.text = "UNION  •  "+Book.title(id)+"   (+1 slot)"
            else:
                button.text = Book.title(id)+"   /   "+UpgradeDb.UPGRADES[Book.ROWS[id][0]+"1"].displayname
            button.tooltip_text = Book.ROWS[id][5] if id < 19 else "Combine both attacks and free one weapon slot."
        else:
            var data = UpgradeDb.UPGRADES[id]
            button.text = data.displayname
            button.icon = load(data.icon)
            button.tooltip_text = data.details
        panel.add_child(button)
        buttons.append(button)
        button.pressed.connect(choose.bind(id))
    var later := Button.new()
    later.text = "Leave for later"
    panel.add_child(later)
    later.pressed.connect(choose.bind(null))
    buttons[0].grab_focus()
    menu.modulate.a = 0.0
    menu.create_tween().tween_property(menu,"modulate:a",1.0,0.18)

func choose(id):
    if not opened:
        return
    if id is int and not combat.ascend(id):
        return
    if id == null:
        current.set_meta("later",true)
    else:
        if hero.get("guitars"):
            hero.guitars.claimed(id)
        drops.erase(current)
        current.queue_free()
    opened = false
    buttons.clear()
    menu.queue_free()
    get_tree().paused = false
    if id is String:
        hero.upgrade_character(id)
    elif id is int:
        combat.flash(id,hero.global_position,92,Color.GOLD,0.75)
        var ribbon := Label.new()
        ribbon.text = ("UNION   /   " if id>=19 else "ASCENDED   /   ")+Book.title(id)
        ribbon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        ribbon.modulate = Color.GOLD
        ribbon.add_theme_constant_override("outline_size",5)
        ribbon.add_theme_font_size_override("font_size",18)
        add_child(ribbon)
        ribbon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
        ribbon.position.y = 45
        var tw := ribbon.create_tween()
        tw.tween_property(ribbon,"position:y",28.0,0.3)
        tw.tween_interval(1.2)
        tw.tween_property(ribbon,"modulate:a",0.0,0.4)
        tw.tween_callback(ribbon.queue_free)
