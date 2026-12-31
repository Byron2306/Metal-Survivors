extends Control
const P = preload("res://Career/progression.gd")
const Band = preload("res://Player/performer.gd")
const Rig = preload("res://Guitars/rig.gd")
const GOLD := Color("ffcf66")
const ICE := Color("77eddf")
const PAPER := Color("fff5df")
const MUTED := Color("bebacd")
const RED := Color("ff826a")
const POSTERS := ["Tour van","Band photo","Guitar rack","Amplifier","Noticeboard"]
const D = preload("res://Career/difficulty.gd")
const Tour = preload("res://Career/tour.gd")
var chart
var canvas := Control.new()
var sheet := Control.new()
var page := ""
const Encore=preload("res://Career/encore.gd")
var queue:Array=[]
var level_mode:=0
var warning:=""
var index := 0
var buttons := []
var wallet
var c
var d
var goal := ""
var busy := false
const Crew = preload("res://Career/band.gd")
var band_return := ""
var cabinet = preload("res://Career/cabinet.gd").new()
var music := AudioStreamPlayer.new()

func _ready():
    wallet = get_node("/root/Global")
    c = wallet.career
    d = c.data
    if not Crew.open(d,P.key(wallet.selected_character)) and not c.locked:
        wallet.selected_character = "res://Textures/Player/axel_sprite.png"
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    add_child(music)
    cabinet.setup(self)
    if wallet.garage_music:
        music.stream = wallet.garage_music
        music.volume_db = -7
        music.finished.connect(func(): music.play())
        music.play(wallet.garage_position)
    add_child(canvas)
    canvas.size = Vector2(640,360)
    art(preload("res://Career/garage.webp"),0,0,640,360,canvas)
    canvas.add_child(sheet)
    sheet.size = canvas.size
    resized.connect(fit)
    fit()
    var first = "report" if wallet.garage_results and not d.last.is_empty() else ""
    if not wallet.garage_results and wallet.garage_page in ["tour","albums","encore"]:
        first = wallet.garage_page
    wallet.garage_page = ""
    wallet.garage_results = false
    show_page(first)

func fit():
    var factor := minf(size.x/640.0,size.y/360.0)
    canvas.scale = Vector2.ONE*factor
    canvas.position = (size-canvas.size*factor)*0.5

func box(color:Color,edge:=Color.TRANSPARENT,border:=0):
    var b := StyleBoxFlat.new()
    b.bg_color = color
    b.border_color = edge
    b.set_border_width_all(border)
    b.set_corner_radius_all(4)
    return b

func place(node,x,y,w,h,parent=null):
    (sheet if parent==null else parent).add_child(node)
    node.position = Vector2(x,y)
    node.size = Vector2(w,h)
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return node

func art(tex,x,y,w,h,parent=null):
    var a := TextureRect.new()
    a.texture = tex
    a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    a.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    place(a,x,y,w,h,parent)
    return a

func panel(x,y,w,h,color,edge:=Color.TRANSPARENT):
    var a := Panel.new()
    a.add_theme_stylebox_override("panel",box(color,edge,1 if edge.a>0 else 0))
    return place(a,x,y,w,h)

func label(t,x,y,w,h,px:=12,color:=PAPER,align:=HORIZONTAL_ALIGNMENT_LEFT):
    var a := Label.new()
    a.text = t
    a.clip_text = true
    a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    a.horizontal_alignment = align
    a.add_theme_color_override("font_color",color)
    a.add_theme_font_size_override("font_size",px)
    a.add_theme_constant_override("outline_size",3)
    a.add_theme_color_override("font_outline_color",Color("0c0b12"))
    return place(a,x,y,w,h)

func button(t,x,y,w,h,fn,primary:=false,px:=12):
    var b := Button.new()
    b.text = t
    b.clip_text = true
    b.focus_mode = Control.FOCUS_ALL
    b.add_theme_font_size_override("font_size",px)
    b.add_theme_stylebox_override("normal",box(Color("85321b") if primary else Color("231f2b"),GOLD if primary else Color("615467"),1))
    b.add_theme_stylebox_override("hover",box(Color("613422"),GOLD,1))
    b.add_theme_stylebox_override("pressed",box(Color("9a3f23"),ICE,2))
    b.add_theme_stylebox_override("focus",box(Color("ffd56a15"),GOLD,2))
    b.add_theme_color_override("font_color",PAPER)
    b.add_theme_color_override("font_focus_color",GOLD)
    place(b,x,y,w,h)
    b.mouse_filter = Control.MOUSE_FILTER_STOP
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.pressed.connect(fn)
    b.mouse_entered.connect(b.grab_focus)
    buttons.append(b)
    return b

func bar(x,y,w,ratio):
    panel(x,y,w,6,Color("453845"))
    if ratio>0:
        panel(x,y,maxf(2,w*minf(ratio,1.0)),6,ICE)

func portrait(id,x,y,w,h):
    if id=="seraphina":
        art(preload("res://Symphony/art.gd").frame("lead",0),x,y,w,h)
        return
    var tex = Band.SHEETS.get(id+"_sprite.png")
    if tex:
        var frame := AtlasTexture.new()
        frame.atlas = tex
        frame.region = Rect2(0,0,tex.get_width()/5.0,tex.get_height())
        var face = art(frame,x,y,w,h)
        if not c.locked: Crew.dress(face,id,Crew.kit(d,id).look)

func show_page(which:String,focus:=0):
    for child in sheet.get_children():
        sheet.remove_child(child)
        child.queue_free()
    buttons.clear()
    if page=="collection" and which!="collection": cabinet.stop()
    page = which
    goal = P.next_goal(d) if not c.locked else c.message
    if page in ["tour","albums"]:
        chart = Tour.new()
        chart.build(self,page=="albums")
        return
    if page=="collection":
        cabinet.build()
    elif page=="":
        home()
        focus = wallet.garage_focus
    else:
        panel(0,0,640,360,Color("070712a8"))
        panel(25,18,590,324,Color("111019f8"),Color("86513b"))
        label({"encore":"ENCORE","setlist":"CUSTOM SETLIST","plus":"NEW GAME PLUS","replace":"REPLACE SETLIST?", "finale":"THE LAST CHORD","lore":"LOST TAPES","kit":"BACKSTAGE","tour":"WORLD TOUR","photo":"THE BAND","rack":"GUITAR VAULT","board":"NOTICEBOARD","report":"GIG REPORT","ledger":"UNLOCKS"}[page],45,30,340,27,18,GOLD)
        label("%s   /   %d Fame"%[c.slot,d.fame],370,30,218,27,12,ICE,HORIZONTAL_ALIGNMENT_RIGHT)
        panel(45,64,550,1,Color("664639"))
        match page:
            "encore": encore()
            "setlist": setlist()
            "plus": plus_page()
            "replace": replace_page()
            "finale": briefing()
            "photo": photo()
            "kit": dressing()
            "lore": lore()
            "rack": rack()
            "board": board()
            "ledger": ledger()
            "report": report()
        if page!="report":
            button("Back",502,294,92,31,back)
    if not buttons.is_empty():
        buttons[clampi(focus,0,buttons.size()-1)].grab_focus()

func home():
    panel(0,0,640,42,Color("0c0913ee"))
    var accent = Color(c.Archive.INK[int(d.get("collection",{}).get("paint",0))])
    panel(0,40,640,2,accent)
    if c.plus:
        label("NEW GAME +",13,3,155,35,17,GOLD)
    elif d.has("endings"):
        label("★  "+("LOST CHOIR" if d.endings.has("secret") else "HEADLINERS"),13,3,155,35,15,GOLD)
        panel(0,40,640,2,GOLD)
    else:
        label("THE GARAGE",13,3,155,35,18,accent)
    label("%s   /   %s"%[c.slot,c.RANKS[c.rank()-1]],167,2,257,31,12,RED if c.slot=="Sandbox" else PAPER)
    var level:int = c.rank()
    var target = c.GATES[level] if level<10 else c.GATES[-1]
    bar(168,31,210,float(d.fame)/target)
    label("%d Fame   /   %d gold"%[d.fame,d.gold],385,2,241,37,13,ICE,HORIZONTAL_ALIGNMENT_RIGHT)
    var xs := [5,165,288,410,533,635]
    for i in 5:
        var x = xs[i]
        var w = xs[i+1]-x-3
        var zone = button("",x,70,w,213,station.bind(i))
        zone.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
        zone.add_theme_stylebox_override("hover",box(Color("ffce6118"),GOLD,1))
        panel(x+3,251,w-6,28,Color("140f17ee"),Color("875844"))
        var title = label(POSTERS[i],x+4,251,w-8,28,12,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
        zone.focus_entered.connect(func(): title.modulate = GOLD)
        zone.focus_exited.connect(func(): title.modulate = Color.WHITE)
    panel(0,286,640,74,Color("0b0912f7"))
    var who = P.key(wallet.selected_character)
    portrait(who,6,289,56,65)
    var m = P.mastery(d,who)
    label("%s   /   Mastery %d"%[who.capitalize(),m.level],65,291,159,24,12,GOLD)
    label("%d XP   •   %d gigs"%[m.xp,d.totals.runs],65,316,157,23,11,MUTED)
    label("NEXT   /   "+goal,223,289,407,24,11,ICE if not c.locked else RED)
    button("Go to goal",223,317,119,31,go_goal,true)
    button("Free Play",350,317,104,31,free_play)
    button("Title",545,317,82,31,back)
    if not d.last.is_empty():
        button("Results",462,317,75,31,show_page.bind("report"),false,11)
    if not d.get("tour",[]).is_empty():
        label("%d / 13 BRONZE"%d.tour.size(),9,44,110,25,11,GOLD)
    var limit=button(limit_text(),119,44,121,25,cycle_limit,true,11)
    limit.name="WeaponLimit"
    limit.tooltip_text="Cycle Classic, then 1 to 6 weapons. Solo keeps the first starter. Aria counts. Passives and guitars unchanged."
    if Encore.unlocked(c) or c.plus or c.plus_exists():
        button("Encore",400,44,98,25,show_page.bind("encore"),true,12)
        if c.finale_open(): button("Last Chord   %d/2"%d.get("endings",{}).size(),502,44,124,25,show_page.bind("finale"),true,11)
        elif c.plus: button("Base career",502,44,124,25,switch_cycle.bind(false),false,11)
    elif c.finale_open():
        button("★   THE LAST CHORD   /   %d of 2"%d.get("endings",{}).size(),400,44,225,25,show_page.bind("finale"),true,11)
    elif d.get("contract","")=="paid":
        label("FIRST BLOOD  ★",480,44,145,25,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)

    if d.has("collection") and not c.locked:
        button("Collection   ◆ %d"%c.Archive.balance(d.collection),246,44,148,25,show_page.bind("collection"),true,11)

func _process(_delta):
    if page=="collection": cabinet.refresh()

func station(i):
    wallet.garage_focus = i
    if i==3:
        wallet.garage_page = "amp"
        leave("res://TitleScreen/meta_progression.tscn")
        return
    if i==1:
        index = 12 if P.key(wallet.selected_character)=="seraphina" else maxi(0,P.BAND.find(P.key(wallet.selected_character)))
    elif i==2:
        index = 0
    show_page(["tour","photo","rack","","board"][i])

func change_band():
    band_return = page
    index = 12 if P.key(wallet.selected_character)=="seraphina" else maxi(0,P.BAND.find(P.key(wallet.selected_character)))
    show_page("photo")

func sing_requiem():
    if busy:return
    get_tree().set_meta("requiem_entry",true)
    leave("res://World/loading_screen.tscn")
    if not busy:get_tree().remove_meta("requiem_entry")

func photo():
    if index==12:
        art(preload("res://Symphony/art.gd").frame("lead",0),43,76,161,173)
        label("Seraphina",216,77,363,33,22,PAPER)
        var stats=P.mastery(d,"seraphina")
        label("SYMPHONIC METAL",216,116,374,22,14,GOLD)
        label("Mastery %d   •   %d XP"%[stats.level,stats.xp],216,148,371,22,12,ICE)
        label("Siren’s Aria gains voices at levels 6, 12 and 18.",216,182,380,22,11,PAPER)
        label("Tome IV + max Aria + boss chest → Dies Irae",216,208,380,22,11,GOLD)
        label("Signature   /   Vox Aeterna   •   Mastery 7",216,239,380,22,11,MUTED)
        pager(13)
        button("Use Seraphina",216,294,137,31,select_artist.bind("seraphina"),true).disabled=c.locked
        button("Backstage",362,294,126,31,show_page.bind("kit"))
        return
    var who = P.BAND[index]
    var m = P.mastery(d,who)
    portrait(who,43,76,161,173)
    label(who.capitalize(),216,77,334,33,22,PAPER)
    label("Mastery %d   •   %d XP"%[m.level,m.xp],216,115,360,24,14,GOLD)
    bar(216,145,347,1.0 if not m.next else float(m.xp-m.base)/(m.next-m.base))
    var next = "%d XP to level %d   /   %s"%( [m.next-m.xp,m.level+1,P.REWARDS[m.level]] ) if m.next else "Maximum mastery"
    label(next,216,154,375,24,12,ICE)
    var available = Crew.open(d,who) and not c.locked
    var level = Crew.kit(d,who).level
    label(Crew.BIOS[index] if level>=2 else "Biography opens at mastery 2",216,179,375,24,11,MUTED)
    var g = P.goals(d).get(who)
    var note = "Founding member"
    if g:
        note = "Recruited" if who in d.get("unlocks",[]) else "%s   %d / %d"%[g[0],mini(g[1],g[2]),g[2]]
    label(note,216,208,375,24,12,GOLD)
    label("Sandbox   /   Full roster" if c.slot=="Sandbox" else ("Tour ready" if available else "Locked for Tour   /   Available in Free Play"),216,235,375,23,11,ICE)
    pager(13)
    button("Use "+who.capitalize() if available else "Locked",216,294,137,31,select_artist.bind(who),true).disabled = not available
    button("Backstage",362,294,126,31,show_page.bind("kit")).disabled = c.locked

func select_artist(who):
    if c.locked or not Crew.open(d,who): return
    wallet.selected_character = "res://Textures/Player/"+who+"_sprite.png"
    back()

func dressing():
    if index==12:
        var cfg=Crew.kit(d,"seraphina")
        art(Rig.icon(28),44,88,155,143)
        label("SERAPHINA    /    Mastery %d"%cfg.level,208,74,374,27,17,GOLD)
        label("Vox Aeterna    •    "+("Unlocked" if 28 in Rig.Vault.available(d) else "Mastery 7"),208,104,379,24,12,ICE)
        for n in [6,9]:
            var y=138 if n==6 else 203
            var won=Crew.token("seraphina",n) in d.unlocks
            var active=cfg.job==n
            label("600 kills + Dies Irae in one Tour gig" if n==6 else "Win Requiem Hall on Headliner or Hellfest",208,y,397,20,12,PAPER)
            var text="Complete" if won else ("Mastery %d"%n if cfg.level<n else ("Cancel" if active else "Accept"))
            button(text,208,y+24,110,27,adjust.bind("job",n),active,11).disabled=won or cfg.level<n or c.locked
            label("+200 Fame" if n==6 else "+400 Fame",330,y+24,183,25,11,GOLD)
        if c.slot=="Sandbox":button("Preview rank",48,248,139,27,adjust.bind("preview",1))
        button("The Band",45,294,137,31,show_page.bind("photo"))
        label("Crescendo    /    M5 four casts    •    M10 three casts",204,294,376,31,11,MUTED)
        return
    var id = P.BAND[index]
    var cfg = Crew.kit(d,id)
    var lv = cfg.level
    var ready = Crew.open(d,id)
    portrait(id,43,76,142,141)
    label(id.capitalize()+"   /   M%d"%lv,43,215,152,24,13,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
    if c.slot=="Sandbox":
        button("Test level   +",46,246,143,30,adjust.bind("preview",0),false,11)
    else:
        label("Tour ready" if ready else "Recruit to equip",43,247,152,24,11,ICE,HORIZONTAL_ALIGNMENT_CENTER)
    var x = 202
    for n in [3,4,6,9]:
        var y = {3:74,4:108,6:166,9:228}[n]
        var action = "Look   /   "+Crew.LOOK[cfg.look]+"     •    3 / 8 / 10"
        if n==4:
            action = "Opener   /   "+(Crew.ALT_NAME[index] if cfg.alt else "Original → "+Crew.ALT_NAME[index])
        if n in [6,9]:
            var head = "Contract +200" if n==6 else "Trial +400"
            action = head+"   /   "+Crew.task(d,id,n)
            if cfg.job==n: action = "✓ "+action
        var blocked = not ready or lv<n or (n in [6,9] and Crew.token(id,n) in d.unlocks)
        var b = button("%d   "%n+action,x,y,392,29,adjust.bind(str(n),n),cfg.job==n,10)
        b.disabled = blocked
    label("5    "+preload("res://Player/native.gd").TEXT[id][1]+" / "+preload("res://Player/native.gd").TEXT[id][2]+("   •   Active" if lv>=5 else "   •   Locked"),x,139,391,24,11,ICE if lv>=5 else MUTED)
    label("7    "+Crew.SIGNATURE[index]+("   •   In Guitar Vault" if index+8 in Rig.Vault.available(d) else "   •   Signature guitar"),x,198,392,24,11,GOLD)
    label("10   Legend   /   "+preload("res://Player/native.gd").TEXT[id][3]+("   •   Active" if lv>=10 else "   •   Locked"),x,259,392,24,11,ICE if lv>=10 else MUTED)
    button("Band photo",45,294,143,31,show_page.bind("photo"))
    label("Choose one Tour objective per artist.",202,294,295,31,11,MUTED)

func adjust(which,n):
    var id = P.BAND[index]
    if not Crew.open(d,id) or c.locked: return
    var cfg = Crew.kit(d,id)
    if cfg.level<n: return
    if which=="preview" and c.slot=="Sandbox":
        if not d.has("preview"): d.preview = {}
        d.preview[id] = cfg.level%10+1
    else:
        if not d.kits.has(id): d.kits[id] = {}
        match n:
            3:
                var next = (cfg.look+1)%4
                d.kits[id].look = next if cfg.level>=Crew.REQUIRE[next] else 0
            4: d.kits[id].alt = not cfg.alt
            6,9:
                if Crew.token(id,n) not in d.unlocks:
                    d.kits[id].job = 0 if cfg.job==n else n
    c.save()
    show_page("kit",maxi(0,[3,4,6,9].find(n)+int(c.slot=="Sandbox")))

func toggle_bare():
    wallet.bare_next = not wallet.bare_next
    var f = buttons.size()-1
    show_page(page)
    buttons[f].grab_focus()

func pager(count):
    button("<",45,294,45,31,cycle.bind(-1,count))
    label("%d / %d"%[index+1,count],92,294,64,31,12,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
    button(">",158,294,45,31,cycle.bind(1,count))

func cycle(direction,count):
    index = posmod(index+direction,count)
    show_page(page,0 if direction<0 else 1)

func rack():
    var row = Rig.LIST[index]
    art(Rig.icon(index),44,83,161,174)
    label(row[0],219,82,373,34,21,Color(row[1]))
    var available=Rig.Vault.available(d)
    var status="Owned" if index in available else "Locked   /   "+row[3]
    if c.slot=="Sandbox" and index in available: status="Sandbox   /   Ready to equip"
    label(status,219,121,374,32,11,GOLD)
    var a = label(row[2],219,158,364,66,13)
    a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var slots="3 slots at start" if wallet.triple_rack else "Slots at start, chest 1 and chest 3"
    label("%d / 29 available   •   "%available.size()+slots,219,230,376,24,11,MUTED)
    button("Fragments   %d / 12"%d.get("fragments",[]).size(),378,294,119,31,open_lore,false,10)
    for j in 4:
        button(["Core","Band","Legend","Forbidden"][j],219+j*94,257,90,25,section.bind(j),false,10)

    pager(Rig.LIST.size())
    button("Book a gig",230,294,150,31,station.bind(0),true)

func board():
    label("FIRST BLOOD   /   +150 Fame",45,77,544,30,17,GOLD)
    label("Accept the contract, then defeat one mini-boss in any stage.",45,110,550,24)
    var state = d.get("contract","")
    if state=="" and d.fame>=500:
        button("Accept contract",45,144,204,32,accept,true)
    else:
        label("Paid   /   +150 Fame" if state=="paid" else ("Active   /   0 of 1" if state=="active" else "Available at 500 Fame   /   %d earned"%d.fame),45,144,535,32,14,ICE)
    label("%d gigs   /   %d wins   /   %d kills   /   %d mini-bosses"%[d.totals.runs,d.totals.wins,d.totals.kills,d.totals.minibosses],45,190,550,25)
    label("%d evolutions   /   %d unions   /   %d guitars"%[d.totals.evolutions,d.totals.unions,Rig.Vault.available(d).size()],45,216,540,25)
    if d.has("collection") and not c.locked:
        button("Rotating contracts",45,249,185,29,cabinet.move_to.bind(4,0,4),true,11)
        label("Three active   /   Earn Record Shards",240,249,341,27,11,ICE)
    button("Tour van",45,294,122,31,station.bind(0))
    button("Unlocks",177,294,134,31,show_page.bind("ledger"))
    if not d.last.is_empty():
        button("Last report",321,294,145,31,show_page.bind("report"))

func accept():
    c.accept_contract()
    show_page("board")

func ledger():
    var goals = P.goals(d)
    var i = 0
    for id in goals:
        var g = goals[id]
        var y = 72+i*25
        label(id.capitalize(),45,y,104,23,12,GOLD)
        label(g[0],154,y,320,23)
        label("Earned" if id in d.get("unlocks",[]) else "%d / %d"%[mini(g[1],g[2]),g[2]],474,y,112,23,12,ICE,HORIZONTAL_ALIGNMENT_RIGHT)
        i += 1
    button("Noticeboard",45,294,137,31,show_page.bind("board"))
    button("Band photo",193,294,130,31,station.bind(1))

func report():
    var r = d.last
    if r.stage=="finale":
        label("THE END OF ALL MUSIC   /   "+r.outcome.to_upper(),48,90,530,40,18,GOLD)
        label("%s   •   %d kills   •   %d XP   •   +%d Fame"%[P.key(r.character).capitalize(),r.kills,r.xp,r.earned],48,144,540,32,13,ICE)
        label("Endings recorded   /   %d of 2"%d.get("endings",{}).size(),48,193,510,26)
        if c.finale_open(): button("The Last Chord",48,290,180,32,show_page.bind("finale"),true)
        button("Garage",460,290,130,32,back)
        return
    var tier := int(r.get("tier",0))
    var name_id = P.key(r.character)
    var m = P.mastery(d,name_id)
    var i = P.stops().find(r.stage)
    if (r.has("certificate") or r.get("bronze",false) or r.get("platinum",false)) and i>=0:
        art(Tour.cover(i),45,79,123,123)
        label(P.ALBUMS[i],37,204,140,24,11,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
    else:
        portrait(name_id,43,82,133,144)
    var difficulty = "Free Play" if r.get("free_play",false) else D.NAMES[tier]
    label(c.STAGES.get(r.stage,"Gig")+"  /  "+difficulty+"  /  "+r.outcome.to_upper(),183,76,418,29,15,D.TINT[tier])
    label("%s   •   Mastery %d   •   %d total XP"%[name_id.capitalize(),m.level,m.xp],183,108,411,24)
    var xp = r.get("xp",r.minutes*10+r.kills+r.gates.size()*50+r.evolutions*100+r.unions*200+int(r.outcome=="win")*300)
    label("+%d Fame     +%d XP"%[r.earned,xp]+("     +%d gold"%r.gold if r.has("gold") else ""),183,139,411,30,16,ICE)
    label("%d kills   /   %d mini-bosses   /   %d evolutions   /   %d unions"%[r.kills,r.gates.size(),r.evolutions,r.unions],183,174,413,24,11)
    var extra = "First Blood paid   /   +150 Fame" if r.get("contract_bonus",0) else ""
    if not extra and not r.get("new_unlocks",[]).is_empty():
        var id = r.new_unlocks[0]
        extra = "Unlocked   /   "+(c.STAGES.get(id.trim_prefix("tour."),id.replace("."," ").capitalize()))
    if r.get("bronze",false):
        extra = "BRONZE   /   Album + boss trophy earned"
        if r.get("contract_bonus",0):
            extra += "   •   First Blood +150"
    elif r.get("free_play",false):
        extra = "Free Play   /   Play on Tour for Bronze"
    elif i>=0 and not extra:
        var best = d.get("records",{}).get(r.stage,{})
        extra = "Tour best   /   %d kills   •   %d min"%[best.get("kills",0),best.get("minutes",0)]
    if tier:
        extra = "+%d difficulty Fame included"%r.get("difficulty_bonus",0)
        if r.has("certificate"):
            extra = r.certificate.to_upper()+" earned   •   "+extra
        if r.get("contract_bonus",0):
            extra += "   •   Contract +150"
    if r.get("platinum",false):
        extra = "PLATINUM   /   Gold and 12 performers"
    if r.get("band_bonus",0):
        extra = "Backstage   •   +%d Fame"%r.band_bonus
    if r.get("bare",false):
        extra = "Bare Bones   /   "+extra
    if r.get("shards",0): extra = "+%d ◆   "%r.shards+extra
    label(extra,183,202,417,25,10,GOLD)
    var next = report_target()
    var note = goal
    if P.complete(d):
        note = "Tour complete   /   World Tour records   •   Finale open"
    elif next!="":
        var g = P.venues(d)[next]
        note = c.STAGES[next]+"   /   "+("Ready to play" if g.ready else "%d of %d Fame"%[d.fame,g.fame])
    if tier and i>=0:
        if r.outcome!="win":
            note = "Retry "+difficulty+"   /   "+D.MOVES[i]
        elif tier==1:
            note = c.STAGES[r.stage]+"   /   Hellfest open"
        else:
            note = "Platinum   /   %d of 12 required wins"%D.artists(d,r.stage)
    if not tier and not r.get("free_play",false) and i>=0 and r.outcome!="win":
        var goals=P.road(d,r.stage)
        var after=P.following(r.stage)
        note = ("Road pass   /   "+(c.STAGES[after]+" open" if after else "Route end")) if goals.count>=2 else "Any 2   /   "+goals.line
    label("NEXT   /   "+note,45,245,545,28,12,ICE)
    if c.STAGES.has(r.stage) and name_id in P.BAND:
        button("Retry gig",45,294,130,31,retry,true)
    var caption = "Next venue" if not P.complete(d) else "Record wall"
    if tier:
        caption = "Hellfest" if tier==1 and r.outcome=="win" else "Tour map"
    button(caption,184,294,146,31,report_map)
    button("Garage",339,294,131,31,back)
    button("Board",480,294,114,31,station.bind(4))

func report_target():
    var r = d.last
    if (r.outcome=="win" or P.road(d,r.stage).count>=2) and not r.get("free_play",false):
        var after = P.following(r.stage)
        if after!="" and after not in d.get("tour",[]):
            return after
    return P.suggest(d)

func report_map():
    wallet.garage_focus = 0
    var k = int(d.last.get("tier",0))
    wallet.tour_tier = 0
    if k>0:
        wallet.tour_tier = mini(2,k+int(d.last.outcome=="win"))
        wallet.tour_stop = P.stops().find(d.last.stage)
        show_page("tour")
        return
    wallet.tour_stop = P.stops().find(report_target())
    show_page("albums" if P.complete(d) else "tour")

func retry():
    var r = d.last
    wallet.selected_character = "res://Textures/Player/"+P.key(r.character)+"_sprite.png"
    wallet.bare_next = r.get("bare",false)
    var gate = P.venues(d)[r.stage]
    play(r.stage,r.get("free_play",false) or (not gate.ready and c.slot!="Sandbox"),int(r.get("tier",0)))

func go_goal():
    wallet.tour_tier = 0
    if P.complete(d):
        wallet.garage_focus = 0
        show_page("finale")
    elif d.fame>=500 and not d.has("contract"):
        station(4)
    else:
        wallet.tour_stop = P.stops().find(P.suggest(d))
        station(0)

func play(stage,free,tier:=0):
    if busy:
        return
    busy = true
    if not free and not Crew.open(d,P.key(wallet.selected_character)):
        busy = false
        station(1)
        return
    if wallet.gig(stage,free,tier)!=OK:
        busy = false
        label("Unable to load stage",168,2,216,30,12,RED)

func free_play():
    wallet.bare_next = false
    var from_map = page in ["tour","albums"]
    wallet.garage_focus = 0 if from_map else 6
    wallet.garage_page = "free_"+page if from_map else "free"
    leave("res://World/player_select.tscn")

func leave(path):
    if not busy:
        busy = get_tree().change_scene_to_file(path)==OK

func back():
    if page=="replace":
        show_page("setlist")
    elif page in ["plus","setlist"]:
        show_page("encore")
    elif page=="lore":
        section_return()
    elif page=="kit":
        show_page("photo",3)
    elif page=="photo" and band_return!="":
        var target = band_return
        band_return = ""
        show_page(target)
    elif page=="":
        leave("res://TitleScreen/menu.tscn")
    else:
        show_page("")

func _unhandled_input(event):
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        back()

func _exit_tree():
    if is_instance_valid(music) and music.is_inside_tree() and music.playing:
        wallet.garage_position = music.get_playback_position()

func section(n:int):
    index = [0,8,20,25][n]
    show_page("rack")

var last_guitar := 0
func open_lore():
    last_guitar=index
    index=0
    for i in 12:
        if P.stops()[i] not in d.get("fragments",[]):
            index=i
            break
    show_page("lore")

func lore():
    var at = Rig.Vault.when(index)
    var found = P.stops()[index] in d.get("fragments",[])
    art(Tour.cover(index),45,93,149,149)
    label(P.GENRES[index],213,84,375,30,18,GOLD)
    label("Recovered" if found else "Tour   /   %d:%02d   •   Follow the violet thread."%[at/60,at%60],213,118,377,28,12,ICE)
    var copy = label(Rig.Vault.STORY[index] if found else "Touch the broken ring within 30 seconds. Missed it? Return on your next gig.",213,151,365,80,13,PAPER)
    copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    label("Forbidden instruments   /   3, 6 and 12 fragments",210,245,380,25,11,MUTED)
    pager(12)
    button("Guitar Vault",222,294,138,31,section_return)

func section_return():
    index=last_guitar
    show_page("rack")

func briefing():
    art(preload("res://Finale/silence.webp"),42,80,177,177)
    label("XIII    /    THE END OF ALL MUSIC",225,77,370,26,16,GOLD)
    label("Twelve champions. Three movements. One last gig.",225,107,370,22,12)
    label("Dodge the red marks. Every record fights beside you.",225,130,370,22,12)
    label("Even the Silent String can shatter The Silence.",225,153,370,22,12,ICE)
    label("Lost tapes   •   %d / 12"%d.get("fragments",[]).size(),225,179,370,23,12,MUTED)
    button("Start finale",225,211,150,34,start_finale.bind(false),true)
    if c.finale_open(true):
        button("Play the lost tapes",384,211,188,34,start_finale.bind(true))
    else:
        label("Find all 12 to remix the ending",383,211,208,34,11,MUTED)
    label("P R E S S I N G S    /    Replay credits",48,262,450,22,11,GOLD)
    for i in 2:
        var route = ["standard","secret"][i]
        if d.get("endings",{}).has(route):
            button(["The Last Chord","The Lost Choir"][i]+"   ×%d"%d.endings[route],48+185*i,294,178,31,replay.bind(route))
        else:
            label("Side "+["A","B"][i]+"   /   Unrecorded",48+185*i,294,178,31,11,MUTED)

func replay(route):
    wallet.credits_route = route
    leave("res://Finale/credits.tscn")

func start_finale(secret):
    if not busy: busy = wallet.last_chord(secret)==OK

func encore():
    if not Encore.unlocked(c):
        label("Finish The Last Chord to unlock challenges in this career.",46,110,548,32,14)
    else:
        var a=Encore.state(d)
        for i in 2:
            var kind=Encore.MODES[i]
            var row=a.records.get(kind,{})
            var y=78+i*55
            button(Encore.TITLE[kind],45,y,152,45,start_mode.bind(kind),true,15)
            label(["12 champions, then The Silence. Race the clock.","Keep your build. Every 12 champions starts a harder lap."][i],210,y,384,22,12)
            var best="Best   /   %d champions"%row.get("best",0)
            if i==0 and row.get("fast",0)>0: best="Fastest   /   "+Encore.clock(row.fast)
            if i==1: best+="    •    Longest   "+Encore.clock(row.get("time",0))
            label(best,210,y+21,384,22,12,ICE)
        button("Custom Setlist",45,188,152,45,open_list,false,14)
        if a.cursor<a.queue.size():
            var next=P.GENRES[P.stops().find(a.queue[int(a.cursor)])]
            button("Play %d/%d    •    %s    /    %s"%[a.cursor+1,a.queue.size(),next,D.NAMES[int(a.tier)]],210,188,384,45,start_mode.bind("setlist"),true)
        else:
            label("Choose up to 13 full gigs. Start each with a fresh build.",210,188,384,45,12)
        var msg="Challenge records are separate. Career rewards stay in World Tour."
        if not a.last.is_empty():
            var l=a.last
            msg="%s   /   %s    •    %d %s    •    %s    •    %d kills"%[Encore.TITLE[l.mode],l.outcome.to_upper(),l.score,"gigs" if l.mode=="setlist" else "bosses",Encore.clock(l.time),l.kills]
        panel(45,246,550,34,Color("252033"))
        label(msg,52,246,536,34,12,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
    if c.plus or c.plus_exists():
        button("Return to base career" if c.plus else "Resume New Game +",45,294,190,31,switch_cycle.bind(false))
    else:
        button("New Game Plus",45,294,190,31,show_page.bind("plus",1))
    label(warning,243,294,252,31,11,RED)

func start_mode(kind):
    if busy: return
    busy=wallet.encore_start(kind)==OK
    if not busy:
        warning="Launch failed. Check the stage and artist."
        show_page("encore")

func switch_cycle(create):
    if not wallet.switch_campaign(create):
        warning="Could not load career. Check save files."
        show_page("encore")
        return
    c=wallet.career
    d=c.data
    if not Crew.open(d,P.key(wallet.selected_character)):
        wallet.selected_character="res://Textures/Player/axel_sprite.png"
    warning=""
    show_page("")

func plus_page():
    label("ONE MORE TOUR",45,78,550,32,18,ICE)
    label("Create a separate career. You can switch back here at any time.",45,114,550,23,13)
    label("KEEP    /    Gold, upgrades, artists, mastery, kits, guitars and fragments.",45,154,550,22,13,GOLD)
    label("RESET    /    Fame, Tour, medals, collection rewards and endings.",45,182,550,22,13)
    label("World Tour enemies gain 30% health, 15% damage and 6% speed.",45,220,550,24,13,RED)
    label("The opening gigs lose their beginner bonus.",45,245,550,22,12,MUTED)
    button("Create New Game +",45,294,195,31,switch_cycle.bind(true),true)

func open_list():
    var a=Encore.state(d)
    queue=a.queue.duplicate()
    level_mode=int(a.tier)
    show_page("setlist")

func setlist():
    label("Pick in play order. Select again to remove.",45,70,385,27,13)
    button(D.NAMES[level_mode]+"   ↻",440,70,154,27,cycle_tier)
    for i in 13:
        var x=45+(i%3)*185
        var y=100+int(i/3.0)*30
        var n=queue.find(P.stops()[i])
        art(Tour.cover(i),x,y,30,30)
        button(("%02d   "%[n+1] if n>=0 else "")+P.GENRES[i],x+32,y,147,30,toggle_stage.bind(i),n>=0,12)
    var ok=Encore.ready(c,queue,level_mode)
    var msg="Choose at least one gig." if queue.is_empty() else "Unlock this difficulty on every selected stage first."
    if ok:
        var key=Encore.key_for("setlist",{"queue":queue,"tier":level_mode})
        var best=d.encore.records.get(key,{}).get("fast",0)
        msg="%d gigs   /   Checkpoint after each win   •   "%queue.size()+("Best "+Encore.clock(best) if best>0 else "No clear yet")
    label(msg,45,252,550,28,13,ICE if ok else RED)
    button("Clear",45,294,90,31,fill_set.bind(false))
    button("All 13",143,294,90,31,fill_set.bind(true))
    if ok: button("Start from gig 1",244,294,190,31,confirm_set,true)

func toggle_stage(i):
    var stage=P.stops()[i]
    if stage in queue: queue.erase(stage)
    else: queue.append(stage)
    show_page("setlist",i+1)

func cycle_tier():
    level_mode=(level_mode+1)%3
    show_page("setlist")

func fill_set(all_stops):
    queue=P.stops().duplicate() if all_stops else []
    show_page("setlist",14 if all_stops else 13)

func confirm_set():
    var a=d.encore
    if a.cursor>0 and a.cursor<a.queue.size(): show_page("replace",1)
    else: launch_set()

func replace_page():
    label("Your current set has %d of %d gigs cleared."%[d.encore.cursor,d.encore.queue.size()],45,105,550,32,16,GOLD)
    label("Starting over replaces this checkpoint. Your best times stay saved.",45,150,550,32,13)
    button("Replace and play",45,294,180,31,launch_set,true)

func launch_set():
    if Encore.compose(c,queue,level_mode): start_mode("setlist")
    else:
        warning="Could not save the setlist."
        show_page("encore")

func limit_text():
    var n=int(get_tree().get_meta("weapon_limit",0))
    return "Weapons   /   "+(["Classic","1 Solo","2","3","4","5","6"][n])

func cycle_limit():
    var tree=get_tree()
    tree.set_meta("weapon_limit",(int(tree.get_meta("weapon_limit",0))+1)%7)
    sheet.get_node("WeaponLimit").text=limit_text()
