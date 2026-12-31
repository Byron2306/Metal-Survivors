extends RefCounted
const A = preload("res://Career/collection.gd")
const P = preload("res://Career/progression.gd")
const D = preload("res://Career/difficulty.gd")
const Book = preload("res://Ascension/catalog.gd")
const Tour = preload("res://Career/tour.gd")
const TABS := ["Book of Metal","Trophies","Bestiary","Soundtrack","Contracts","Shards"]
var room
var tab := 0
var pos := 0
var genre := 0
var deck := AudioStreamPlayer.new()
var playing := -1
var error := ""
var meter
var elapsed
var tint

func setup(host):
    room=host
    room.add_child(deck)
    deck.volume_db=-7
    deck.finished.connect(advance)

func stop():
    deck.stream_paused=false
    deck.stop()
    deck.stream=null
    playing=-1
    room.music.stream_paused=false

const Songs=preload("res://Symphony/setlist.gd")
func track_at(n):
    if n<36:return A.TRACKS[n/3][n%3]
    var playlist=Songs.tracks()
    return playlist[n-36] if n-36<playlist.size() else ""

func advance():
    for offset in 39:
        var k = (playing+1+offset)%39
        if (k<36 and ResourceLoader.exists(track_at(k))) or (k>=36 and FileAccess.file_exists(track_at(k))):
            pos=k
            play()
            return
    stop()

func play():
    var path = track_at(pos)
    if playing==pos and (deck.playing or deck.stream_paused):
        deck.stream_paused=not deck.stream_paused
    elif (pos>=36 and FileAccess.file_exists(path)) or (pos<36 and ResourceLoader.exists(path)):
        var audio = Songs.decode(path) if pos>=36 else load(path)
        if audio is AudioStreamMP3:
            deck.stream=audio.duplicate()
            deck.stream.loop=false
            deck.stream_paused=false
            room.music.stream_paused=true
            playing=pos
            deck.play()
        else: error="Track unavailable"
    else: error="Missing local MP3"
    room.show_page("collection",8)

func move_to(t:int,k:int,focus:int):
    if tab==3 and t!=3: stop()
    tab=t
    pos=posmod(k,[26,13,17 if genre==12 else 18,39,1,6][tab])
    error=""
    room.show_page("collection",focus)

func flip(n:int):
    move_to(tab,pos+n,6 if n<0 else 7)

func change_genre(n:int):
    genre=posmod(genre+n,13)
    move_to(2,0,8 if n<0 else 9)

func transact(kind:String,i:int,focus:int):
    error=""
    if not A.transaction(room.c,kind,i): error="Unable to save"
    room.show_page("collection",focus)

func line(msg,x,y,w,h,px,color):
    return room.label(msg,x,y,w,h,px,color)

func copy_line(msg,x,y,w,h,px,color):
    var l=line(msg,x,y,w,h,px,color)
    l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    return l

func paintbox(col):
    room.panel(44,108,134,166,Color("201c29"),col)
    room.panel(51,115,120,120,Color("0b0a12"),Color("534553"))

func caption(s):
    room.label(s,47,237,128,32,11,tint,HORIZONTAL_ALIGNMENT_CENTER)

func build():
    var a = room.d.collection
    tint=Color(A.INK[int(a.paint)])
    var owned=0
    for k in a.stamps:
        if k.begins_with("medal."): owned+=1
    room.panel(0,0,640,360,Color("090716e0"))
    room.panel(24,17,592,326,Color("121019fa"),tint)
    line("THE COLLECTION",44,25,298,34,19,tint)
    room.label("%d / 48 records     ◆  %d shards"%[owned,A.balance(a)],320,28,275,29,12,room.PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
    for i in 6:
        room.button(TABS[i],44+92*i,65,89,29,move_to.bind(i,0,i),tab==i,10)
    if tab!=4:
        room.button("‹  Prev",44,295,65,30,flip.bind(-1),false,11)
        room.button("Next  ›",113,295,65,30,flip.bind(1),false,11)
        paintbox(tint)
    match tab:
        0: book()
        1:
            room.art(Tour.cover(pos),53,117,116,116)
            caption("ALBUM   %02d / 13"%(pos+1))
            line(P.ALBUMS[pos],195,106,399,29,17,tint)
            var id = P.stops()[pos]
            var b = room.d.records.get(id,{})
            line(P.GENRES[pos]+"   /   "+P.CITIES[pos]+"   •   %d wins"%b.get("wins",0),195,135,394,22,12,room.PAPER)
            for k in 4:
                var earned = a.stamps.has("medal.%d.%d"%[pos,k])
                var cup = Tour.Trophy.new()
                cup.metal=D.TINT[k] if earned else Color("504957")
                room.place(cup,216+k*98,164,48,48)
                cup.scale=Vector2(2,2)
                room.label(D.MEDALS[k],193+98*k,212,94,23,11,D.TINT[k] if earned else room.MUTED,HORIZONTAL_ALIGNMENT_CENTER)
            line("Platinum   /   Gold and %d of 12 performers"%D.artists(room.d,id),195,247,396,22,11,room.ICE)
            room.button("Record wall",195,295,125,30,room.show_page.bind("albums"))
        2: bestiary(a)
        3: soundtrack()
        4:
            line("ONE TOUR GIG   /   All three active",44,101,396,24,13,tint)
            for j in 3:
                var row=A.JOBS[int(a.jobs[j])]
                var y=131+j*47
                room.panel(44,y,551,42,Color("231f2b"))
                line(row[0],53,y,111,42,11,room.PAPER)
                line(row[1],165,y,230,42,11,room.ICE)
                line("+%d ◆"%row[2],396,y,55,42,12,tint)
                room.button("Replace",481,y+6,106,30,transact.bind("replace",j,6+j),false,11)
            line("%d completed   •   Paid at gig end. Unfinished goals stay."%a.completed,44,294,438,30,11,room.MUTED)
        5:
            var color = Color(A.INK[pos])
            for i in 9:
                var height = [14,36,54,28,76,94,54,28,16][i]
                room.panel(61+12*i,221-height,8,height,color)
            caption("GARAGE LIGHTS")
            line(A.PAINT[pos],195,110,390,32,20,color)
            var bought=pos in a.owned.map(A.as_int)
            line("Owned" if bought else "%d Record Shards"%A.PRICES[pos],195,146,384,25,14,tint)
            copy_line("Change the Garage marquee and Collection trim. Earn shards from road passes, medals, first discoveries and contracts.",195,180,378,82,12,room.PAPER)
            var active=pos==int(a.paint)
            var action="Equipped" if active else ("Equip" if bought else "Buy and equip")
            room.button(action,195,295,160,30,transact.bind("paint",pos,8),true).disabled=active or (not bought and A.balance(a)<A.PRICES[pos])
    if error!="": line(error,363,295,134,30,10,room.RED)
    room.button("Garage",500,295,94,30,room.back)

func book():
    var known = pos in room.d.discoveries.map(A.as_int)
    var pair = pos>=19
    room.art(Book.icon(pos),65,128,92,92).modulate=Color.WHITE if known else Color("68566b")
    caption(("UNION " if pair else "RECIPE ")+"%02d / %d"%[pos-18 if pair else pos+1,7 if pair else 19])
    line(Book.title(pos) if known else ("Hidden union" if pair else "Undiscovered evolution"),193,107,398,29,17,tint)
    if pair:
        var u = Book.UNIONS[pos-19]
        for j in 2:
            room.art(Book.icon(u[j]),195,143+43*j,38,38)
            line(Book.title(u[j]),242,143+43*j,348,38,13,room.PAPER)
        copy_line("Bring both active evolutions to another boss chest. The union frees one weapon slot.",194,233,393,47,11,room.ICE)
    else:
        var row = Book.ROWS[pos]
        var items=[row[0]+"1",row[1]]
        for j in 2:
            var meta = A.DB.UPGRADES[items[j]]
            if ResourceLoader.exists(meta.icon): room.art(load(meta.icon),195,142+j*41,36,36)
            var rank = (5 if row[0]=="galdr" else 4) if j==0 else int(row[1].right(1))
            line("%s   /   Level %d"%[meta.displayname,rank],239,142+j*41,349,36,12,room.PAPER)
        copy_line(row[5] if known else "Max both in the same gig. Open a boss chest and choose the evolution.",194,229,393,49,12,room.ICE)
    room.button("Weapons",194,295,97,30,move_to.bind(0,0,8),not pair,11)
    room.button("Unions",297,295,90,30,move_to.bind(0,19,9),pair,11)
    line("%d / 26 found"%room.d.discoveries.size(),394,295,100,30,11,tint)

func bestiary(a):
    var count=0
    var total=17 if genre==12 else 18
    var entry=pos+2 if genre==12 and pos>=12 else pos+1
    var id=A.enemy_id(genre,entry)
    var seen=a.seen.get(id,{})
    var preview=room.c.root=="user://all_access/" and seen.get("gig",0)==0
    if preview and genre!=12:
        seen=seen.duplicate()
        preview_entry(id,seen)
    for j in total:
        if a.seen.has(A.enemy_id(genre,j+2 if genre==12 and j>=12 else j+1)):count+=1
    caption("FINAL BOSS" if entry==18 else "ENEMY   %02d / %d"%[pos+1,total])
    line(P.GENRES[genre]+"   •   %d / %d"%[count,total],195,110,395,29,17,tint)
    if genre==12 and not seen.is_empty():
        var art=preload("res://Symphony/art.gd")
        room.art(art.frame("lead",6) if entry==18 else art.frame("cast",pos),55,119,112,112)
    elif seen.has("art") and ResourceLoader.exists(seen.art):
        var frame=AtlasTexture.new()
        frame.atlas=load(seen.art)
        frame.region=Rect2(Vector2.ZERO,frame.atlas.get_size()/Vector2(seen.cols,seen.rows))
        room.art(frame,55,119,112,112)
    else:
        room.art(Tour.cover(genre),55,119,112,112).modulate=Color("514554")
    if seen.is_empty():
        line("Unseen",195,149,392,28,14,room.MUTED)
        copy_line("Reach the final boss at 19:40." if entry==18 else "Encounter this enemy in "+P.CITIES[genre]+" to log its combat stats.",195,185,387,62,12,room.PAPER)
    else:
        line(("Final boss" if entry==18 else "Enemy %02d"%(pos+1))+"   /   "+("Gig %d"%seen.gig if seen.gig else ("All Access" if preview else "Legacy victory")),195,148,386,28,14,room.ICE)
        line("First encounter stats" if seen.gig else ("Base stats" if preview and seen.has("hp") else "Encounter again for combat stats"),195,186,376,24,12,room.MUTED)
        line("HP %s    •    Damage %s    •    Speed %s"%[seen.get("hp","—"),seen.get("enemy_damage","—"),snappedf(seen.get("movement_speed",0),0.1) if seen.has("movement_speed") else "—"],195,215,397,28,12,room.PAPER)
    room.button("‹ Genre",195,295,100,30,change_genre.bind(-1))
    room.button("Genre ›",303,295,100,30,change_genre.bind(1))

func soundtrack():
    var album=pos/3
    room.art(Tour.cover(album),53,117,116,116)
    caption("TRACK   %02d / 39"%(pos+1))
    line(P.GENRES[album]+"   /   "+P.ALBUMS[album],195,108,399,30,14,tint)
    var title = track_at(pos).get_file().get_basename().replace("+"," ").strip_edges().trim_suffix(".mp3")
    copy_line(title,195,141,393,62,16,room.PAPER)
    elapsed=line("",195,209,397,26,12,room.ICE)
    room.panel(195,246,385,6,Color("443447"))
    meter=room.panel(195,246,1,6,tint)
    room.button(("Resume" if deck.stream_paused else "Pause") if pos==playing else "Play",195,295,88,30,play,true)
    room.button("Stop",290,295,63,30,halt)
    refresh()

func halt():
    stop()
    room.show_page("collection",8)

func refresh():
    if tab!=3 or not is_instance_valid(meter) or room.page!="collection": return
    var t=deck.get_playback_position() if playing>=0 else 0.0
    var length=deck.stream.get_length() if deck.stream else 0.0
    meter.size.x=385*clampf(t/maxf(length,0.1),0,1)
    elapsed.text=("Playing %02d   /   %d:%02d   •   %d:%02d"%[playing+1,int(t)/60,int(t)%60,int(length)/60,int(length)%60]) if playing>=0 else "Select a track from the installed game"

# Read just the selected entry. No spawns, no enemy AI, no invented encounter stats.
func preview_entry(id:String,seen:Dictionary):
    var path="res://Enemy/"+id+".tscn"
    if not ResourceLoader.exists(path):return
    var scene=load(path)
    if not scene is PackedScene:return
    var unit=scene.instantiate()
    var face=unit.get_node_or_null("Sprite2D")
    if face is Sprite2D and face.texture and face.texture.resource_path.begins_with("res://Textures/"):
        seen.art=face.texture.resource_path
        seen.cols=face.hframes
        seen.rows=face.vframes
    for key in ["hp","movement_speed","enemy_damage"]:
        if key in unit:seen[key]=unit.get(key)
    unit.free()
