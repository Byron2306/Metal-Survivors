extends Control

const DB = preload("res://Utility/upgrade_db.gd")
var player
var god: CheckButton
var status: Label
var list: VBoxContainer
var scroll: ScrollContainer
var rows := {}
var tabs := {}
var jumps := {}
const Editor = preload("res://Player/GUI/run_editor.gd")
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
    cap_button=button(head,"Weapons: Classic",cycle_limit,128)
    cap_button.tooltip_text="Run only. Cycles through limits that fit the weapons you already have."
    god = CheckButton.new()
    god.text = "God mode"
    god.toggled.connect(func(on):
        get_node("/root/Global").practice()
        player.debug_god_mode = on
    )
    head.add_child(god)
    button(head,"Resume   [F3]",close)
    var bar := HBoxContainer.new()
    box.add_child(bar)
    tabs.weapon = button(bar,"Weapons",switch.bind("weapon"),82)
    tabs.upgrade = button(bar,"Power-ups",switch.bind("upgrade"),82)
    tabs.evo=button(bar,"Evos",switch.bind("evo"))
    tabs.union=button(bar,"Unions",switch.bind("union"))
    button(bar,"Phase 2",phase.bind(2))
    button(bar,"Phase 3",phase.bind(3))
    button(bar,"Chest",chest)
    var clock := HBoxContainer.new()
    box.add_child(clock)
    var hint := Label.new()
    hint.text = "Jump  -10s"
    hint.modulate = Color("ffbd57")
    clock.add_child(hint)
    for gate in Editor.GATES + [Editor.FINAL]:
        var title := "Final" if gate == Editor.FINAL else "Mini %d" % (Editor.GATES.find(gate)+1)
        var text := "%s  %02d:%02d" % [title, int(gate / 60.0), gate % 60]
        var b := button(clock,text,jump.bind(gate))
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        jumps[gate] = b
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
    update_limit()
    god.set_pressed_no_signal(player.debug_god_mode)
    player.editor_button.hide()
    show()
    switch(kind)
    refresh_clock()

func close() -> void:
    hide()
    player.editor_button.show()
    Input.mouse_mode = old_mouse
    get_tree().paused = false

func switch(category: String) -> void:
    kind = category
    for id in tabs:
        tabs[id].disabled = id == kind
    for child in list.get_children():
        list.remove_child(child)
        child.queue_free()
    rows.clear()
    if kind in ["evo","union"]:
        specials()
        return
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
    get_node("/root/Global").practice()
    status.text = player.run_editor.set_rank(player,base,rank)
    refresh()

func refresh_clock() -> void:
    var sp = get_tree().get_first_node_in_group("enemy_spawner")
    for gate in jumps:
        jumps[gate].disabled = not sp or sp.boss_spawned or sp.time >= gate or sp._miniboss_spawned.has(gate)

func jump(gate: int = Editor.FINAL) -> void:
    get_node("/root/Global").practice()
    status.text = player.run_editor.jump(get_tree(),gate)
    refresh_clock()

func chest() -> void:
    get_node("/root/Global").practice()
    player.cases.drop(player.global_position)
    status.text = "Chest dropped at your feet. Resume to open."

func phase(which: int) -> void:
    get_node("/root/Global").practice()
    var method := "_enter_phase%d" % which
    for enemy in get_tree().get_nodes_in_group("enemy"):
        if enemy.has_method(method):
            enemy.call(method)
            status.text = "Requested phase %d" % which
            return
    status.text = "No matching boss in play"

func singer():
    var stage=player.get_parent()
    var song=stage if stage.has_method("choir") else stage.get_node_or_null("Aria")
    return song if song and song.get("singer") else null

func specials():
    var book=Editor.BOOK
    for id in (range(19) if kind=="evo" else range(19,26)):
        var row=HBoxContainer.new()
        list.add_child(row)
        var face=TextureRect.new()
        face.custom_minimum_size=Vector2(30,30)
        face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        face.texture=book.icon(id)
        row.add_child(face)
        var title=book.title(id)
        var b=button(row,title,grant.bind(id))
        b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        b.alignment=HORIZONTAL_ALIGNMENT_LEFT
        if id>=19:
            var pair=book.UNIONS[id-19]
            b.text+="    /    "+book.title(pair[0])+" + "+book.title(pair[1])
        else:b.tooltip_text=book.ROWS[id][5]
        b.clip_text=true
        b.tooltip_text=b.text+"  "+b.tooltip_text
        if id in player.ascensions.active:
            b.disabled=true
            b.text="✓  "+b.text
    if kind=="evo" and singer():
        var b=button(list,"Dies Irae    /    Seraphina",grant.bind(26))
        b.disabled=singer().evolved
    status.text="Pick directly. No chest or passive required. Each result uses one weapon slot."
    scroll.scroll_vertical=0

func grant(id:int):
    var w=get_node("/root/Global")
    if not OS.is_debug_build():return
    w.practice()
    if w.career.slot!="Sandbox":return
    var msg=""
    if id==26:
        var song=singer()
        if not song:return
        song.evolved=true
        song.cooldown=0.0
        song.refresh()
        msg="Dies Irae"
    else:msg=player.run_editor.special(player,id)
    var y=scroll.scroll_vertical
    switch(kind)
    scroll.set_deferred("scroll_vertical",y)
    status.text=msg

var cap_button:Button
func update_limit():
    cap_button.disabled=player.silent_run
    cap_button.text="Weapons: "+("Vow" if player.silent_run else ["Classic","1 Solo","2","3","4","5","6"][player.weapon_limit])

func cycle_limit():
    if player.silent_run:return
    var used=player._owned_bases_count(player.collectedWeapons)+int(player.aria_slot)
    var next=(player.weapon_limit+1)%7
    while next!=0 and next<used:next=(next+1)%7
    if next!=player.weapon_limit:
        get_node("/root/Global").practice()
        player.weapon_limit=next
    update_limit()
    status.text="Run only. Remove unwanted weapons with Off before lowering the limit."
