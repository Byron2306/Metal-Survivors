extends Control
const P = preload("res://Career/progression.gd")
const MAP = preload("res://Career/world.webp")
const COVERS = preload("res://Career/albums.webp")
const INK := Color("0c0b13")
const BRONZE := Color("f1a564")
const COLORS := [Color("aff06e"),Color("5ee5ff"),Color("ff89cb")]
const PINS := [Vector2(483,316),Vector2(326,436),Vector2(971,698),Vector2(1596,367),
    Vector2(231,318),Vector2(433,388),Vector2(895,188),Vector2(997,385),
    Vector2(1625,753),Vector2(594,667),Vector2(1216,457),Vector2(737,159)]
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
    var tex := AtlasTexture.new()
    tex.atlas = COVERS
    var cell := COVERS.get_size()/Vector2(4,3)
    tex.region = Rect2(Vector2(i%4,floori(i/4.0))*cell+Vector2.ONE*2,cell-Vector2.ONE*4)
    return tex

func build(r,sleeves:bool):
    room = r
    collection = sleeves
    gates = P.venues(r.d)
    var total := 0
    for stage in stops:
        if stage in r.d.get("tour",[]):
            total += 1
    r.panel(0,0,640,360,INK)
    r.label("RECORD WALL" if collection else "WORLD TOUR",12,3,154,31,18,r.GOLD)
    r.label("UNDERGROUND   /   %d of 12 Bronze"%total,167,4,235,29,12,BRONZE)
    var status = "%s   /   %d Fame"%[r.c.slot,r.d.fame]
    r.label(status,399,4,228,29,12,r.ICE,HORIZONTAL_ALIGNMENT_RIGHT)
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
        var won:bool = stops[i] in r.d.get("tour",[])
        b.add_theme_color_override("font_color",BRONZE if won else (COLORS[line] if gates[stops[i]].ready else Color("aaa2b6")))
        if collection:
            var sleeve = r.art(cover(i),x+16,y+4,63,63)
            if won:
                r.place(Trophy.new(),x+65,y+46,22,22)
            if not won:
                sleeve.modulate = Color("484054")
            r.label(P.GENRES[i],x+1,y+67,93,20,10,BRONZE if won else r.MUTED,HORIZONTAL_ALIGNMENT_CENTER)
        else:
            r.panel(x+2,y+4,3,16,BRONZE if won else (COLORS[line] if gates[stops[i]].ready else Color("584f62")))
    var actions = [
        r.button("Tour map" if collection else "Albums",10,322,89,30,toggle),
        r.button("Performer",104,322,99,30,r.change_band),
        r.button("Free Play",208,322,94,30,r.free_play),
        r.button("Garage",307,322,95,30,r.back)
    ]
    r.label("Tour complete  •  Finale sealed" if total==12 else "Finale sealed  /  12 Bronze required",409,322,221,30,12,r.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
    start = r.button("",420,272,199,33,launch,true)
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
    var chosen:int = r.wallet.tour_stop
    if chosen<0 or chosen>=12:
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
    var won:bool = id in d.get("tour",[])
    var ready:bool = g.ready and not room.c.locked
    var color = COLORS[floori(i/4.0)]
    var best = d.get("records",{}).get(id,{})
    var art = room.art(cover(i),420,48,62,62)
    details.append(art)
    if not won:
        art.modulate = Color("bfb7c4")
    details.append(room.label(P.GENRES[i],489,48,135,21,14,color))
    details.append(room.label(P.CITIES[i],489,69,135,20,12,room.PAPER))
    details.append(room.label("ACT %d   /   "%g.act+("BRONZE" if won else ("OPEN" if ready else "LOCKED")),489,89,135,20,10,BRONZE if won else room.MUTED))
    row(P.ALBUMS[i],114,23,15,room.GOLD)
    if won:
        var cup := Trophy.new()
        details.append(room.place(cup,461,90,22,22))
        row("Boss trophy earned   •   Bronze",139,19,11,BRONZE)
    else:
        row("Beat the boss to earn this album",139,19,11,room.MUTED)
    var prior:String = g.previous
    var need = "Opening gig   /   No prior win"
    if not prior.is_empty():
        need = ("Won   /   " if prior in d.get("tour",[]) else "Win   /   ")+room.c.STAGES[prior]
    row(need,161,20,12,room.ICE if prior.is_empty() or prior in d.get("tour",[]) else room.RED)
    row("%d / %d Fame"%[d.fame,g.fame] if g.fame else "No Fame required",181,19,12,room.ICE if d.fame>=g.fame else room.RED)
    if best.is_empty():
        row("No recorded bests yet",207,21,11,room.MUTED)
        row("Four mini-bosses   /   Boss 19:40",229,19,11,room.MUTED)
    else:
        row("Best   /   %d kills   •   %d min"%[best.kills,best.minutes],204,20,11,room.PAPER)
        row("%d minis   •   %d evolutions"%[best.minis,best.evolutions],224,19,11,room.PAPER)
    row("%d tracked wins   /   %d performers"%[best.get("wins",0),best.get("artists",[]).size()],244,18,10,room.MUTED)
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
        room.play(stops[picked],false)

func toggle():
    room.show_page("tour" if collection else "albums")

func point(i:int) -> Vector2:
    return PINS[i]*size/MAP.get_size()

func pin_at(at:Vector2) -> int:
    var dist := 13.0
    var index := -1
    for i in 12:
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
    for route in [(line+1)%3,(line+2)%3,line]:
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
    for i in 12:
        var pos := point(i)
        var tint:Color = COLORS[floori(i/4.0)]
        var won:bool = stops[i] in room.d.get("tour",[])
        if won:
            tint = BRONZE
        if i==picked:
            draw_arc(pos,10.5+sin(pulse),0,TAU,32,Color.WHITE,1.5,true)
        draw_circle(pos,8,INK,true,-1,true)
        draw_circle(pos,6.5,tint,gates[stops[i]].ready,-1.0 if gates[stops[i]].ready else 1.4,true)
        draw_string(ThemeDB.fallback_font,pos+Vector2(-6,3.5),str(i%4+1),HORIZONTAL_ALIGNMENT_CENTER,12,9,INK if gates[stops[i]].ready else tint)

class Trophy extends Control:
    func _draw():
        var metal := Color("f1a564")
        draw_circle(Vector2(11,11),11,Color("241417"),true,-1,true)
        draw_arc(Vector2(6,8),3,PI/2,PI*1.5,12,metal,1.5,true)
        draw_arc(Vector2(16,8),3,-PI/2,PI/2,12,metal,1.5,true)
        draw_colored_polygon(PackedVector2Array([Vector2(5,4),Vector2(17,4),Vector2(15,11),Vector2(11,14),Vector2(7,11)]),metal)
        draw_line(Vector2(11,12),Vector2(11,17),metal,2)
        draw_line(Vector2(6,17),Vector2(16,17),metal,2)
        draw_line(Vector2(8,5),Vector2(9,10),Color("fff2b2"),1.5,true)
