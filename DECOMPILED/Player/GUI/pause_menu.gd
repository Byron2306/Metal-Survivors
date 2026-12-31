class_name PauseMenu
extends Control

signal resume_requested
signal quit_requested

const DESIGN := Vector2(1200,660)
const IVORY := Color("fff4dd")
const GOLD := Color("ffc14d")
const ASH := Color("bec1cd")
const STEEL := Color("252836")
const DARK := Color("101019")
const RED := Color("ce382d")
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const MID := HORIZONTAL_ALIGNMENT_CENTER
static var enemies_killed := 0
static var containers_smashed := 0
static var coins_collected := 0
static var total_damage_dealt := 0
static var weapon_damage := {}

var layer := CanvasLayer.new()
var shade := ColorRect.new()
var panel := Control.new()
var controls: Array[Button] = []
var page := -1
var confirming := false
var title_font: Font

func _ready() -> void:
    hide()
    process_mode = Node.PROCESS_MODE_WHEN_PAUSED
    add_to_group("pause_menu")
    reset_stats()
    layer.layer = 110
    layer.hide()
    add_child(layer)
    shade.color = Color(0.018,0.012,0.032,0.81)
    layer.add_child(shade)
    shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    shade.add_child(panel)
    panel.size = DESIGN
    panel.texture_filter = TEXTURE_FILTER_LINEAR
    shade.resized.connect(layout)
    if ResourceLoader.exists("res://Font/metal lord.otf"):
        title_font = load("res://Font/metal lord.otf")

func layout() -> void:
    var k := minf(shade.size.x / 1260.0, shade.size.y / 710.0)
    panel.scale = Vector2.ONE * k
    panel.position = (shade.size - DESIGN * k) * 0.5

func open() -> void:
    page = -1
    confirming = false
    show()
    layer.show()
    layout()
    rebuild()

func close() -> void:
    hide()
    layer.hide()
    var owner_button := get_viewport().gui_get_focus_owner()
    if owner_button and panel.is_ancestor_of(owner_button):
        owner_button.release_focus()

func _input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        if confirming:
            back()
        else:
            resume_requested.emit()

func place(node: Control, rect: Rect2) -> void:
    panel.add_child(node)
    node.position = rect.position
    node.size = rect.size
    if not node is Button:
        node.mouse_filter = MOUSE_FILTER_IGNORE

func box(x,y,w,h,tint: Color) -> void:
    var fill := ColorRect.new()
    fill.color = tint
    place(fill,Rect2(x,y,w,h))

func label(value, x,y,w,h, px:int, tint:Color=IVORY, align=HORIZONTAL_ALIGNMENT_LEFT, metal=false) -> void:
    var l := Label.new()
    var font := title_font if metal and title_font else ThemeDB.fallback_font
    var line := str(value)
    while px>16 and (font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > w or font.get_height(px)>h):
        px -= 1
    l.text = line
    l.clip_text = true
    l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    l.horizontal_alignment = align
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.add_theme_font_override("font",font)
    l.add_theme_font_size_override("font_size",px)
    l.add_theme_color_override("font_color",tint)
    place(l,Rect2(x,y,w,h))

func icon(tex: Texture2D,x,y,side) -> void:
    if not tex:
        return
    var view := TextureRect.new()
    view.texture = tex
    view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    place(view,Rect2(x,y,side,side))

func button(caption:String, x:int, w:int, action:Callable, primary=false) -> void:
    var b := Button.new()
    b.text = caption
    b.add_theme_font_size_override("font_size",23)
    b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    for state in ["normal","hover","pressed","focus"]:
        var style := StyleBoxFlat.new()
        style.bg_color = Color("881e20") if primary else STEEL
        if state == "hover" or state == "pressed":
            style.bg_color = style.bg_color.lightened(0.18)
        style.border_color = GOLD if state == "focus" else (RED if primary else Color("515465"))
        style.set_border_width_all(3 if state == "focus" else 2)
        style.draw_center = state != "focus"
        style.set_corner_radius_all(5)
        b.add_theme_stylebox_override(state,style)
    b.pressed.connect(action)
    place(b, Rect2(x,574,w,60))
    controls.append(b)

func rebuild(focus_index := 0) -> void:
    controls.clear()
    for n in panel.get_children():
        panel.remove_child(n)
        n.queue_free()
    box(0,0,1200,660,Color("5b5360"))
    box(3,3,1194,654,DARK)
    box(3,3,1194,8,RED)
    box(3,11,1194,94,Color("24171f"))
    label("PAUSED",32,17,335,79,61,GOLD,0,true)
    var hero := get_tree().get_first_node_in_group("player")
    var seconds := int(stat(hero,"time",0))
    var portrait := stat(hero,"sprite",null) as Sprite2D
    if portrait and portrait.texture:
        var image := AtlasTexture.new()
        image.atlas = portrait.texture
        image.region = Rect2(Vector2.ZERO,portrait.texture.get_size()/Vector2(portrait.hframes,portrait.vframes))
        icon(image,389,13,87)
    var id := str(get_node("/root/Global").selected_character).get_file().trim_suffix("_sprite.png")
    label(id.to_upper()+"   /   LV "+str(stat(hero,"experience_level",1)),488,19,405,35,25)
    label("%d / %d HP" % [stat(hero,"hp",0),stat(hero,"maxhp",0)],488,55,405,32,22,ASH)
    label("%02d:%02d" % [floori(seconds/60.0),seconds%60],902,18,260,74,48,IVORY,RIGHT)
    if confirming:
        label("END THIS RUN?",80,207,1040,92,56,GOLD,MID,true)
        label("Return to the title screen and leave this run behind.",80,315,1040,55,28,IVORY,MID)
        button("KEEP PLAYING",284,304,resume_requested.emit,true)
        button("END RUN",612,304,quit_requested.emit)
    else:
        var metrics := [["KILLS",enemies_killed],["DAMAGE",total_damage_dealt],["GOLD FOUND",coins_collected],["SMASHED",containers_smashed],["ENEMIES",get_tree().get_node_count_in_group("enemy")]]
        for i in metrics.size():
            var x := 29 + 230*i
            box(x,120,220,78,STEEL)
            label(metrics[i][0],x+14,125,192,28,18,ASH)
            label(number(metrics[i][1]),x+14,149,192,45,31,GOLD)
        stats(hero)
        if page < 0:
            equipment(hero)
        else:
            damage_chart()
        button("RESUME",29,263,resume_requested.emit,true)
        button("DAMAGE REPORT" if page < 0 else "LOADOUT",308,264,toggle)
        if page >= 0 and weapon_damage.size()>6:
            button("PREV",590,120,change.bind(-1))
            button("NEXT",724,120,change.bind(1))
        if page < 0:
            var graphics=get_tree().get_first_node_in_group("metal_graphics")
            if graphics:
                button("FX   /   "+graphics.NAMES[graphics.preset],590,307,cycle_fx)
        button("QUIT TO TITLE",916,253,ask)
    for i in controls.size():
        var prev := controls[posmod(i-1,controls.size())].get_path()
        var following := controls[(i+1)%controls.size()].get_path()
        controls[i].focus_neighbor_left = prev
        controls[i].focus_neighbor_right = following
        controls[i].focus_previous = prev
        controls[i].focus_next = following
    controls[focus_index].grab_focus()

func cycle_fx():
    var graphics=get_tree().get_first_node_in_group("metal_graphics")
    if graphics:
        graphics.cycle()
        rebuild(2)

func ask():
    confirming = true
    rebuild()

func back():
    confirming = false
    rebuild()

func toggle():
    page = 0 if page < 0 else -1
    rebuild(1)

func change(step:int):
    page = posmod(page+step,ceili(weapon_damage.size()/6.0))
    rebuild(2 if step < 0 else 3)

func stat(hero:Node, key:String, fallback=1.0) -> Variant:
    return hero.get(key) if hero and key in hero else fallback

func pct(v:float) -> String:
    return str(roundi(v*100))+"%"

func stats(h:Node):
    var trait_node=stat(h,"soul",null)
    if trait_node:
        var row=trait_node.TEXT[trait_node.id]
        label(row[0]+"   /   "+row[1],30,207,590,25,17,GOLD)
        label("M5   "+row[2]+"     •     M10   "+row[3]+"     /     %d crits"%trait_node.crits,30,232,590,20,13,GOLD)
    else:label("PLAYER STATS",30,210,590,38,24,GOLD)
    var luck:float = h.get_effective_luck() if h and h.has_method("get_effective_luck") else stat(h,"luck_base",0.25)
    var crit:float = h.get_effective_crit_chance() if h and h.has_method("get_effective_crit_chance") else stat(h,"crit_chance",0.0)
    var power:float = h.get_effective_crit_damage_multiplier() if h and h.has_method("get_effective_crit_damage_multiplier") else stat(h,"crit_damage_multiplier",1.5)
    var rows := [
        ["Attack",pct(stat(h,"damage_multiplier"))],["Area",pct(1.0+stat(h,"spell_size",0))],
        ["Cooldown",pct(-stat(h,"spell_cooldown",0))],["Shot speed",pct(stat(h,"projectile_speed_multiplier"))],
        ["Extra shots",stat(h,"additional_attacks",0)],["Duration",pct(stat(h,"effect_duration_multiplier"))],
        ["Crit chance",pct(crit)],["Crit damage",pct(power)],
        ["Max HP",stat(h,"maxhp",0)],["Armor",floori(h.armor*0.8) if trait_node and trait_node.id=="jesse" else stat(h,"armor",0)],
        ["Regen","%.1f/s" % stat(h,"hp_regen_per_sec",0)],["Move speed",roundi(stat(h,"movement_speed",60))],
        ["Pickup bonus","%+d" % stat(h,"pickup_radius_bonus",0)],["Luck",pct(luck)],
        ["XP gain",pct(stat(h,"xp_multiplier"))],["Gold gain",pct(stat(h,"gold_multiplier"))]]
    for i in rows.size():
        var x := 29 + floori(i/8.0)*310
        var y := 255 + (i%8)*37
        box(x,y,300,36,Color("20212d") if i%2==0 else Color("191a24"))
        label(rows[i][0],x+12,y,180,36,21,ASH)
        label(rows[i][1],x+194,y,94,36,21,IVORY,RIGHT)

func equipment(hero:Node):
    for row in 2:
        var y := 210 + 137*row
        label("WEAPONS" if row==0 else "POWER-UPS",674,y,492,38,24,GOLD)
        var slots := stat(hero,"collectedWeapons" if row==0 else "collectedUpgrades",null) as Node
        for i in 6:
            var x := 674 + i*84
            box(x,y+45,74,74,STEEL)
            if slots and i < slots.get_child_count():
                var slot := slots.get_child(i)
                var art := stat(slot,"texture_node",null) as TextureRect
                if art and art.texture:
                    icon(art.texture,x+4,y+49,66)
                    continue
            label("–",x,y+45,74,74,28,Color("666976"),MID)
    var budget = stat(hero,"shot_budget",null)
    if budget:
        label("Active attacks",674,503,300,40,21,ASH)
        label("%d / %d" % [budget.live.size(),budget.LIMIT],990,503,178,40,23,IVORY,RIGHT)

func damage_chart():
    var names := weapon_damage.keys()
    names.sort_custom(func(a,b): return weapon_damage[a] > weapon_damage[b])
    label("WEAPON DAMAGE",674,210,370,38,24,GOLD)
    if names.is_empty():
        label("No damage dealt yet",674,310,492,45,23,ASH,MID)
        return
    label("%d / %d" % [page+1,ceili(names.size()/6.0)],1048,210,120,38,20,ASH,RIGHT)
    for i in mini(6,names.size()-page*6):
        var key:String = names[i+page*6]
        var amount:int = weapon_damage[key]
        var y := 252 + i*50
        var title := key.get_file().get_basename().capitalize()
        label("Other" if title in ["Unknown",""] else title,674,y,342,34,21)
        label(number(amount),1018,y,150,34,21,GOLD,RIGHT)
        box(674,y+35,494,5,STEEL)
        box(674,y+35,494.0*amount/maxi(1,weapon_damage[names[0]]),5,RED)

func number(n:int) -> String:
    if n >= 1000000:
        return "%.2fM" % (n/1000000.0)
    if n >= 1000:
        return "%.1fK" % (n/1000.0)
    return str(n)

static func add_enemy_kill() -> void:
    enemies_killed += 1

static func add_container_smash() -> void:
    containers_smashed += 1

static func add_coins(amount: int) -> void:
    coins_collected += amount

static func add_damage(weapon_name: String, damage: int) -> void:
    total_damage_dealt += damage
    if not weapon_damage.has(weapon_name):
        weapon_damage[weapon_name] = 0
    weapon_damage[weapon_name] += damage

static func reset_stats() -> void:
    enemies_killed = 0
    containers_smashed = 0
    coins_collected = 0
    total_damage_dealt = 0
    weapon_damage.clear()

func get_total_damage_dealt() -> int:
    return total_damage_dealt

func get_weapon_damage() -> Dictionary:
    # Return a shallow copy so callers don't accidentally mutate the shared dict.
    return weapon_damage.duplicate(true)

func get_enemies_killed() -> int:
    return enemies_killed

func get_coins_collected() -> int:
    return coins_collected

# End of PauseMenu
