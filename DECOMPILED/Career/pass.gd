extends CanvasLayer
# A compact title card for profile selection and a read-only in-run badge.
var title := false
var banner := Button.new()
var details := Label.new()
var wallet
var prior := ""
var elapsed := 0.0

func _ready():
    layer = 99
    process_mode = Node.PROCESS_MODE_ALWAYS
    wallet = get_node("/root/Global")
    add_child(banner)
    banner.clip_text = true
    banner.focus_mode = Control.FOCUS_NONE
    banner.add_theme_font_size_override("font_size",11)
    banner.add_theme_color_override("font_color",Color("ffdb67"))
    banner.pressed.connect(next_slot)
    banner.visible = false
    add_child(details)
    details.mouse_filter = Control.MOUSE_FILTER_IGNORE
    details.add_theme_font_size_override("font_size",11)
    details.add_theme_constant_override("outline_size",4)
    details.add_theme_color_override("font_outline_color",Color("120d1c"))
    details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    get_viewport().size_changed.connect(layout)
    layout()
    refresh()

func layout():
    var size := get_viewport().get_visible_rect().size
    banner.size = Vector2(330,25)
    banner.position = Vector2(size.x-335,3)
    details.size = Vector2(size.x,20)
    details.position = Vector2(0, size.y-25 if title else size.y-51)

var digits := ""
var last_digit := 0
const Access=preload("res://Career/all_access.gd")
var notice=""
var until_ms=0
func guitar_code(event:InputEventKey) -> bool:
    if not OS.is_debug_build():return false
    if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
        digits=""
        return false
    var now=Time.get_ticks_msec()
    if now-last_digit>3500:digits=""
    if KEY_F10 in [event.keycode,event.physical_keycode]:
        digits="999"
    else:
        var digit=-1
        for k in [event.keycode,event.physical_keycode,event.unicode]:
            if k>=KEY_0 and k<=KEY_9:digit=k-KEY_0
            elif k>=KEY_KP_0 and k<=KEY_KP_9:digit=k-KEY_KP_0
            if digit>=0:break
        if digit<0:
            digits=""
            return false
        digits=(digits+str(digit)).right(3)
    last_digit=now
    if digits=="999":
        notice="ALL ACCESS   /   M10   •   MAX PASSIVES   •   29 GUITARS   /   000 returns" if Access.grant(wallet) else "Could not open All Access. Check profile storage."
    elif digits.ends_with("28") or digits in ["666","000"]:
        var target=wallet.regular_slot if digits=="000" else "Sandbox"
        if wallet.career.slot!=target or wallet.career.root==Access.ROOT or wallet.career.transient:wallet.switch_profile(target)
        wallet.triple_rack=digits=="666" and wallet.career.slot=="Sandbox" and not wallet.career.locked
        notice="Career   /   "+target if digits=="000" else ("SANDBOX   /   29 guitars   •   3 slots   /   999 for all unlocks" if wallet.triple_rack else "Sandbox   /   Chest slots")
        if wallet.career.slot!=target or wallet.career.locked or wallet.career.root==Access.ROOT:notice="Profile switch blocked"
    else:return true
    digits=""
    until_ms=now+4000
    refresh()
    return true

func _input(event):
    if not title or not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.keycode==KEY_F2:
        get_tree().set_meta("title_hints",not get_tree().get_meta("title_hints",false))
        refresh()
        get_viewport().set_input_as_handled()
        return
    if guitar_code(event):
        get_viewport().set_input_as_handled()
        return
    if event.keycode == KEY_F6:
        next_slot()
    elif event.keycode == KEY_F7 and OS.is_debug_build() and wallet.career.slot=="Sandbox":
        var c = wallet.career
        c.data.fame = c.GATES[c.rank()] if c.rank()<10 else 0
        c.save()
        refresh()
    else:
        return
    get_viewport().set_input_as_handled()

func next_slot():
    if not title:
        return
    var c = wallet.career
    until_ms=0
    var options := ["Fresh"]
    if c.has_legacy():
        options.push_front("Imported")
    if OS.is_debug_build():
        options.append("Sandbox")
    wallet.switch_profile(options[(options.find(c.slot)+1)%options.size()])
    refresh()

var intro_seconds=5.0
var passed=false
func _process(delta):
    if not get_tree().paused:intro_seconds=maxf(0,intro_seconds-delta)
    elapsed += delta
    if elapsed >= 0.25:
        elapsed = 0.0
        refresh()

func refresh():
    var c = wallet.career
    banner.text = "[F6]  "+c.status().replace("   •   "," • ")
    banner.tooltip_text = c.status()
    var summary := ""
    if title:
        if not c.data.last.is_empty():
            summary = "Last gig   •   %s   •   +%d Fame" % [c.data.last.outcome.to_upper(),c.data.last.earned]
        else:
            summary = "Select a career with F6 or click the rank above"
        if c.slot=="Sandbox":
            summary = "SANDBOX   •   29 guitars   /   "+("3 slots" if wallet.triple_rack else "Chest slots")+"   •   000 returns to career"
    elif c.data.run.is_empty() and not c.data.last.is_empty():
        summary = "+%d Fame    /    " % c.data.last.earned + c.status()
        if c.data.last.outcome in ["loss","win"]:
            show_report()
    elif c.slot=="Sandbox" and c.data.run.get("stage")!="finale":
        summary = "SANDBOX   /   "+("Practice only" if c.transient else "Test profile")
    if not title and not c.data.run.is_empty() and c.data.run.get("tier",0)>0:
        var mode = int(c.data.run.tier)
        var i = c.Progress.stops().find(c.data.run.stage)
        summary = ("SANDBOX   •   " if c.slot=="Sandbox" else "")+c.D.NAMES[mode]+"   /   "+c.D.MOVES[i]+("   •   Echo" if mode==2 else "")
    if not title and not c.data.run.is_empty() and not c.data.run.get("free_play",false) and c.data.run.get("tier",0)==0 and c.data.run.stage in c.STAGES:
        var road = c.Progress.road(c.data,c.data.run.stage,c.data.run)
        summary = road.line+"   /   "+("Pass earned" if road.count>=2 else "Any 2")
    if not title and c.data.run.get("bare",false):
        summary = "BARE BONES" + ("   /   "+summary if summary else "")
    if not title and c.mode=="setlist" and not c.data.run.is_empty():
        var a=c.data.encore
        summary="SETLIST   %d/%d   /   %s"%[a.cursor+1,a.queue.size(),c.D.NAMES[int(a.tier)]]
    if not c.message.is_empty():
        summary = c.message
    if not title and not passed and summary.contains("Pass earned"):
        passed=true
        intro_seconds=3.5
    details.visible=title or c.data.run.is_empty() or not c.message.is_empty() or get_tree().get_meta("show_road_notes",false) or (intro_seconds>0 and c.slot!="Sandbox")
    if title:
        banner.visible=get_tree().get_meta("title_hints",false)
        details.visible=banner.visible or c.locked or not c.message.is_empty()
    if title and c.root==Access.ROOT:summary="ALL ACCESS   /   000 returns to career"
    if title and Time.get_ticks_msec()<until_ms:
        details.visible=true
        summary=notice
    details.text = summary
    details.modulate = Color("ff8064") if c.locked or c.slot=="Sandbox" else Color("ffda7e")

var reporting := false
func show_report():
    if reporting or (wallet.career.transient and wallet.career.host==null):
        return
    reporting = true
    var settled = wallet.career
    await get_tree().create_timer(1.6,true).timeout
    if is_inside_tree() and wallet.career==settled and settled.data.run.is_empty() and get_tree().current_scene:
        wallet.return_home(true)
