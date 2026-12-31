extends CanvasLayer

const Book = preload("res://Ascension/catalog.gd")
var hero
var combat
var drops := []
var menu: Control
var current: Sprite2D
var opened := false
var buttons := []
var board
const PanelUI = preload("res://Ascension/road_case.gd")

func _ready():
    hero = get_parent()
    combat = hero.get_node("Ascensions")
    layer = 90
    process_mode = Node.PROCESS_MODE_ALWAYS

func drop(at: Vector2):
    if hero.has_meta("pit"): at=hero.get_meta("pit").safe_drop(at)
    var box := Sprite2D.new()
    box.texture = PanelUI.CLOSED
    box.top_level = true
    box.z_index = 15
    box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    hero.add_child(box)
    box.global_position = at
    box.scale = Vector2.ONE * 0.16
    drops.append(box)
    combat.flash(26,at,48,Color.GOLD,0.6)

func _process(_delta):
    if get_tree().paused or opened or hero.hp <= 0:
        return
    for box in drops:
        var dist = hero.global_position.distance_to(box.global_position)
        box.offset.y = sin(Time.get_ticks_msec()*0.005)*12 - 25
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
    board = PanelUI.new()
    menu.add_child(board)
    var heading = "Choose an Ascension" if choices else "Boss Chest"
    var hint = "Choose one reward"
    if choices.is_empty():
        hint = "Max a weapon and its paired power-up to evolve it."
        for row in Book.ROWS:
            if row[0]+"1" in hero.collected_upgrades and not combat.spent.has(row[0]):
                hint = "Max %s + %s for %s" % [UpgradeDb.UPGRADES[row[0]+"1"].displayname,UpgradeDb.UPGRADES[row[1]].displayname,row[2]]
                break
        var saved = hero.upgrade_options.duplicate()
        for i in 3:
            var key = hero.get_random_item()
            if key != null:
                choices.append(key)
        hero.upgrade_options.assign(saved)
        if choices.is_empty():
            choices.append("food")
    for id in choices:
        var button: Button
        if id is int:
            var desc: String
            if id >= 19:
                var pair = Book.UNIONS[id-19]
                desc = "%s + %s. Frees one weapon slot." % [Book.title(pair[0]),Book.title(pair[1])]
            else:
                desc = Book.ROWS[id][5]
            button = board.card(Book.icon(id),Book.title(id),desc,"UNION" if id>=19 else "EVOLUTION")
        else:
            var data = UpgradeDb.UPGRADES[id]
            button = board.card(load(data.icon),data.displayname,data.details,data.get("level",""))
        buttons.append(button)
        button.pressed.connect(choose.bind(id))
    board.finish(heading,hint,choose.bind(null))

func _input(event):
    if not opened or not is_instance_valid(board):
        return
    if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE):
        get_viewport().set_input_as_handled()
        choose(null)
    elif not board.revealed and (event.is_action_pressed("ui_accept") or event is InputEventMouseButton):
        get_viewport().set_input_as_handled()
    elif board.revealed and board.pages>1:
        var step := 0
        if event.is_action_pressed("ui_left"):
            step=-1
        elif event.is_action_pressed("ui_right"):
            step=1
        elif event is InputEventMouseButton and event.pressed:
            if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
                step=1
            elif event.button_index==MOUSE_BUTTON_WHEEL_UP:
                step=-1
        if step:
            get_viewport().set_input_as_handled()
            board.turn(step)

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
        if hero.get("soul") and randf()<hero.get_effective_luck()*0.5:
            get_node("/root/Global").add_gold(25)
            hero.soul.show_hit("+25 GOLD",hero.global_position)
        current.queue_free()
    if id!=null and hero.get_parent().has_node("Aria"):
        hero.get_parent().get_node("Aria").call_deferred("choir")
    opened = false
    buttons.clear()
    menu.hide()
    menu.queue_free()
    board = null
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
