extends Control
const P = preload("res://Career/progression.gd")
const D = preload("res://Career/difficulty.gd")
var mode := 0
var tabs := []
const MAP = preload("res://Career/world.webp")
const COVERS = preload("res://Career/albums.webp")
const INK := Color("0c0b13")
const BRONZE := Color("f1a564")
const COLORS := [Color("aff06e"),Color("5ee5ff"),Color("ff89cb"),Color("ffcf84")]
const PINS := [Vector2(483,316),Vector2(326,436),Vector2(971,698),Vector2(1596,367),
    Vector2(231,318),Vector2(433,388),Vector2(895,188),Vector2(997,385),
    Vector2(1625,753),Vector2(594,667),Vector2(1216,457),Vector2(737,159),Vector2(973,296)]
var room
var stops := P.stops()
var gates := {}
var picked := -1
var collection := false
var details := []
var start
var tiles := []
var pulse := 0.0

static func cover(i:int):
    if i==12:return preload("res://Symphony/art.gd").sheet("cover")
    var tex := AtlasTexture.new()
    tex.atlas = COVERS
    var cell := COVERS.get_size()/Vector2(4,3)
    tex.region = Rect2(Vector2(i%4,floori(i/4.0))*cell+Vector2.ONE*2,cell-Vector2.ONE*4)
    return tex

func build(r,sleeves:bool):
    room = r
    collection = sleeves
    mode = r.wallet.tour_tier
    gates = P.venues(r.d)
    var counts := [0,0,0]
    for stage in stops:
        gates[stage].ready = D.allowed(r.d,stage,mode,gates[stage].ready)
        for tier in 3:
            if D.won(r.d,stage,tier):
                counts[tier] += 1
    var total := 0
    for stage in stops:
        if stage in r.d.get("tour",[]):
            total += 1
    r.panel(0,0,640,360,INK)
    r.label("RECORD WALL" if collection else "WORLD TOUR",10,3,134,31,15,r.GOLD)
    var status = "%s   /   %d Fame"%[r.c.slot,r.d.fame]
    r.label(status,485,4,146,29,10,r.ICE,HORIZONTAL_ALIGNMENT_RIGHT)
    if not collection:
        r.art(MAP,10,38,392,196)
    r.panel(409,38,221,278,Color("191622"),Color("65505a"))
    r.place(self,10,38,392,196)
    if not collection:
        mouse_filter = Control.MOUSE_FILTER_STOP
    for i in 12:
        var col := i%4
        var line := floori(i/4.0)
        var x := 10+99*col
        var y := 240+26*line
        if collection:
            y = 38+93*line
        var b = r.button("" if collection else P.GENRES[i],x,y,95,89 if collection else 24,activate.bind(i),false,10)
        tiles.append(b)
        b.focus_entered.connect(select.bind(i))
        var won:bool = D.won(r.d,stops[i],mode)
        var medal = D.medal(r.d,stops[i])
        var metal = D.TINT[3 if medal==3 else mode]
        b.add_theme_color_override("font_color",metal if won else (COLORS[line] if gates[stops[i]].ready else Color("aaa2b6")))
        if collection:
            var sleeve = r.art(cover(i),x+16,y+4,63,63)
            if medal>=0:
                var cup = Trophy.new()
                cup.metal = D.TINT[medal]
                r.place(cup,x+65,y+46,22,22)
            if medal<0:
                sleeve.modulate = Color("484054")
            r.label(P.GENRES[i],x+1,y+67,93,20,10,metal if won else r.MUTED,HORIZONTAL_ALIGNMENT_CENTER)
        else:
            r.panel(x+2,y+4,3,16,metal if won else (COLORS[line] if gates[stops[i]].ready else Color("584f62")))
    var hall=r.button("Vienna  /  Requiem Hall"+("   ✓" if D.won(r.d,"hall",mode) else ""),409,322,221,30,activate.bind(12),false,11)
    hall.focus_entered.connect(select.bind(12))
    hall.add_theme_color_override("font_color",COLORS[3])
    tiles.append(hall)
    var actions = [
        r.button("Tour map" if collection else "Albums",8,322,74,30,toggle),
        r.button("Performer",85,322,78,30,r.change_band),
        r.button("Free Play",166,322,74,30,r.free_play),
        r.button("Garage",243,322,59,30,r.back)
    ]

    start = r.button("",420,272,199,33,launch,true)
    for k in 3:
        var tab = r.button(D.NAMES[k]+" "+str(counts[k])+"/13",139+115*k,4,112,29,switch_tier.bind(k),mode==k,10)
        tab.add_theme_color_override("font_color",D.TINT[k])
        tab.tooltip_text = "Q / E   •   LB / RB   •   "+D.MEDALS[k]
        tabs.append(tab)
    var bare = r.button("Bare / "+("ON" if r.wallet.bare_next else "OFF"),305,322,98,30,r.toggle_bare,r.wallet.bare_next,11)
    bare.tooltip_text = "One gig without amplifier upgrades or mastery perks. Win to recruit Artie."
    for i in 12:
        var b = tiles[i]
        var col = i%4
        b.focus_neighbor_left = tiles[i+3 if col==0 else i-1].get_path()
        b.focus_neighbor_right = tiles[i-3 if col==3 else i+1].get_path()
        b.focus_neighbor_top = (actions[col] if i<4 else tiles[i-4]).get_path()
        b.focus_neighbor_bottom = (actions[col] if i>=8 else tiles[i+4]).get_path()
    for j in 4:
        actions[j].focus_neighbor_top = tiles[8+j].get_path()
        actions[j].focus_neighbor_bottom = tiles[j].get_path()
    hall.focus_neighbor_left=bare.get_path()
    hall.focus_neighbor_top=tiles[11].get_path()
    bare.focus_neighbor_right=hall.get_path()
    actions[3].focus_neighbor_right=bare.get_path()
    tiles[11].focus_neighbor_right=hall.get_path()
    var chosen:int = r.wallet.tour_stop
    if chosen<0 or chosen>=13:
        chosen = stops.find(P.suggest(r.d))
    select(chosen)
    tiles[chosen].grab_focus()

func row(t,y,h,px,color):
    var a = room.label(t,418,y,203,h,px,color,HORIZONTAL_ALIGNMENT_CENTER)
    details.append(a)

func select(i:int):
    if picked==i:
        return
    picked = i
    room.wallet.tour_stop = i
    for item in details:
        item.get_parent().remove_child(item)
        item.queue_free()
    details.clear()
    var id = stops[i]
    var g = gates[id]
    var d = room.d
    var won:bool = D.won(d,id,mode)
    var medal = D.medal(d,id)
    var metal = D.TINT[3 if medal==3 else mode]
    var ready:bool = g.ready and not room.c.locked
    var color = COLORS[floori(i/4.0)]
    var best = d.get("charts",{}).get(D.key(id,mode),{})
    var art = room.art(cover(i),420,48,62,62)
    details.append(art)
    if not won:
        art.modulate = Color("bfb7c4")
    details.append(room.label(P.GENRES[i],489,48,135,21,14,color))
    details.append(room.label(P.CITIES[i],489,69,135,20,12,room.PAPER))
    details.append(room.label("ACT %d   /   "%g.act+(D.MEDALS[mode].to_upper() if won else ("OPEN" if ready else "LOCKED")),489,89,135,20,10,metal if won else room.MUTED))
    row(P.ALBUMS[i],114,23,15,room.GOLD)
    if won:
        var cup := Trophy.new()
        cup.metal = metal
        details.append(room.place(cup,461,90,22,22))
        row("Highest record   /   "+D.MEDALS[medal],139,19,11,D.TINT[medal])
    else:
        row("Beat the boss for "+D.MEDALS[mode],139,19,11,room.MUTED)
    var prior:String = g.previous
    var need = "Opening gig   /   No prior win"
    if not prior.is_empty():
        need = ("Won   /   " if prior in d.get("tour",[]) else "Win   /   ")+room.c.STAGES[prior]
    if mode:
        need = ("Beat "+D.NAMES[mode-1]+" here") if not ready else "Ready   /   +%d%% base Fame"%D.BONUS[mode]
        row(need,161,20,11,room.ICE if ready else room.RED)
        row(D.MOVES[i]+("   •   Echo" if mode==2 else ""),181,19,12,color)
        row("Best   /   %d kills   •   %d min"%[best.kills,best.minutes] if best else "No recorded bests yet",204,20,11,room.PAPER)
        row("%d wins   •   %d minis   •   %d evos"%[best.wins,best.minis,best.evolutions] if best else "Four mini-bosses   /   Boss 19:40",224,19,10,room.MUTED)
        row("Platinum   /   Gold + %d / 12 needed"%D.artists(d,id),244,18,10,D.TINT[3] if medal==3 else room.MUTED)
    else:
        var goal = P.road(d,id if ready else prior)
        row("ROAD PASS   /   %d of 3"%goal.count if ready else "At "+room.c.STAGES.get(prior,"opening gig"),161,20,12,room.ICE)
        for j in 3:
            var target:int = P.TARGETS[(i if ready else maxi(0,i-1))%4][j]
            var hit:bool = goal.best[j]>=target
            row(("✓  " if hit else "")+["Kills","Level","Minutes"][j]+"   %d / %d"%[mini(goal.best[j],target),target],181+19*j,18,11,room.ICE if hit else room.PAPER)
        var tip = "Any 2 open the next stop" if ready else "Any 2 or win + %d Fame"%g.fame
        if ready and (i%4==3 or i==12): tip = "Any 2 earn the final road pass"
        if goal.count>=2: tip = "Pass earned   •   %s"%("Route end" if i%4==3 or i==12 else "Next stop open")
        row(tip,242,21,10,room.GOLD)
    start.disabled = not ready
    start.text = ("Replay" if won else "Play")+"   /   "+P.key(room.wallet.selected_character).capitalize() if ready else ("Save unavailable" if room.c.locked else "Venue locked")
    start.focus_neighbor_left = tiles[i].get_path()
    start.focus_neighbor_top = tiles[i].get_path()
    queue_redraw()

func activate(i:int):
    select(i)
    if not start.disabled:
        start.grab_focus()

func launch():
    if not start.disabled:
        room.play(stops[picked],false,mode)

func switch_tier(k:int):
    room.wallet.tour_tier = posmod(k,3)
    room.show_page(room.page)

func _input(event):
    var dir := 0
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_Q: dir = -1
        if event.keycode==KEY_E: dir = 1
    if event is InputEventJoypadButton and event.pressed:
        if event.button_index==JOY_BUTTON_LEFT_SHOULDER: dir = -1
        if event.button_index==JOY_BUTTON_RIGHT_SHOULDER: dir = 1
    if dir:
        get_viewport().set_input_as_handled()
        switch_tier(mode+dir)

func toggle():
    room.show_page("tour" if collection else "albums")

func point(i:int) -> Vector2:
    return PINS[i]*size/MAP.get_size()

func pin_at(at:Vector2) -> int:
    var dist := 13.0
    var index := -1
    for i in 13:
        var gap := at.distance_to(point(i))
        if gap<dist:
            index = i
            dist = gap
    return index

func _gui_input(event):
    if collection:
        return
    if event is InputEventMouseMotion:
        mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if pin_at(event.position)>=0 else Control.CURSOR_ARROW
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        var hit := pin_at(event.position)
        if hit>=0:
            tiles[hit].grab_focus()
            activate(hit)
            accept_event()

func _process(delta):
    if not collection and is_inside_tree():
        pulse += delta*3
        queue_redraw()

func _draw():
    if picked<0 or not is_instance_valid(room):
        return
    if collection:
        return
    var line := floori(picked/4.0)
    for route in range(3):
        var color:Color = COLORS[route]
        for i in range(route*4,route*4+3):
            var a := point(i)
            var b := point(i+1)
            var path := PackedVector2Array()
            for n in 25:
                var f := n/24.0
                path.append(a.lerp(b,f)+Vector2.UP*minf(24,a.distance_to(b)*0.18)*sin(f*PI))
            draw_polyline(path,Color("090d17ae"),3.0,true)
            draw_polyline(path,Color(color,1.0 if line==route else 0.37),1.7 if line==route else 1.0,true)
            if line==route:
                var tip := path[13]
                var v := (tip-path[12]).normalized()
                draw_colored_polygon(PackedVector2Array([tip+v*4,tip-v*3+v.orthogonal()*3,tip-v*3-v.orthogonal()*3]),color)
    for i in 13:
        var pos := point(i)
        var tint:Color = COLORS[floori(i/4.0)]
        var won:bool = D.won(room.d,stops[i],mode)
        if won:
            tint = D.TINT[mode]
        if i==picked:
            draw_arc(pos,10.5+sin(pulse),0,TAU,32,Color.WHITE,1.5,true)
        draw_circle(pos,8,INK,true,-1,true)
        draw_circle(pos,6.5,tint,gates[stops[i]].ready,-1.0 if gates[stops[i]].ready else 1.4,true)
        draw_string(ThemeDB.fallback_font,pos+Vector2(-6,3.5),("V" if i==12 else str(i%4+1)),HORIZONTAL_ALIGNMENT_CENTER,12,9,INK if gates[stops[i]].ready else tint)

class Trophy extends Control:
    var metal:Color = Color("f1a564")
    func _draw():
        draw_circle(Vector2(11,11),11,Color("241417"),true,-1,true)
        draw_arc(Vector2(6,8),3,PI/2,PI*1.5,12,metal,1.5,true)
        draw_arc(Vector2(16,8),3,-PI/2,PI/2,12,metal,1.5,true)
        draw_colored_polygon(PackedVector2Array([Vector2(5,4),Vector2(17,4),Vector2(15,11),Vector2(11,14),Vector2(7,11)]),metal)
        draw_line(Vector2(11,12),Vector2(11,17),metal,2)
        draw_line(Vector2(6,17),Vector2(16,17),metal,2)
        draw_line(Vector2(8,5),Vector2(9,10),Color("fff2b2"),1.5,true)
