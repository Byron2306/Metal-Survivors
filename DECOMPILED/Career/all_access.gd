extends RefCounted
const Profile=preload("res://Career/profile.gd")
const P=preload("res://Career/progression.gd")
const A=preload("res://Career/collection.gd")
const V=preload("res://Guitars/vault.gd")
const ROOT="user://all_access/"
static func grant(w):
    if not OS.is_debug_build() or not w.career.data.run.is_empty():return false
    var c=Profile.new()
    if not c.load_slot("Sandbox",w.META_UPGRADES,ROOT):return false
    var d=c.data
    d.gold=maxi(d.gold,999999)
    for k in w.META_UPGRADES:d.meta_upgrades[k]=w.META_UPGRADES[k].max_level
    d.fame=maxi(d.fame,c.GATES.back())
    d.peak=maxi(100,d.get("peak",0))
    d.bare_win=true
    d.contract="paid"
    d.preview={}
    d.tour=P.stops()
    d.clears=P.stops()
    d.fragments=P.stops()
    d.fragments.erase("hall")
    d.discoveries=range(26)
    if not d.has("endings"):d.endings={}
    for route in ["standard","secret"]:d.endings[route]=maxi(1,d.endings.get(route,0))
    for id in P.BAND:
        if not d.performers.has(id):d.performers[id]=c.blank().totals
        var row=d.performers[id]
        row.kills=maxi(row.kills,P.XP.back())
        for n in [6,9]:
            var mark=c.Crew.token(id,n)
            if mark not in d.unlocks:d.unlocks.append(mark)
    for k in d.totals:
        d.totals[k]=maxi(d.totals[k],{"kills":195000,"minibosses":156,"runs":39,"wins":39,"minutes":780,"evolutions":19,"unions":7}[k])
    for i in P.stops().size():
        var stage=P.stops()[i]
        for tier in range(-1,3):
            var table=d.records if tier<0 else d.charts
            var key=stage if tier<0 else c.D.key(stage,tier)
            var best=table.get(key,{})
            best.artists=P.BAND.duplicate()
            var baseline={"gigs":13,"wins":13,"kills":1500,"minutes":20,"peak":60,"minis":4,"evolutions":6}
            for k in baseline:best[k]=maxi(best.get(k,0),baseline[k])
            table[key]=best
    var old=d.collection
    d.erase("collection")
    A.init(d)
    var a=d.collection
    a.seen.merge(old.seen,true)
    a.stamps.merge(old.stamps)
    a.owned=range(A.PAINT.size())
    for k in ["jobs","cursor","paint","completed"]:a[k]=old[k]
    a.payout=maxi(old.payout,9999)
    for i in 13:
        for n in range(1,19):
            if i==12 and n==13:continue
            var id=A.enemy_id(i,n)
            if not a.seen.has(id):a.seen[id]={"gig":0}
    for i in V.CATALOG.size():V.grant(d,i)
    if not c.save():return false
    w.career=c
    w.triple_rack=true
    w.bare_next=false
    w.tour_stop=-1
    w.tour_tier=0
    w.pending_tier=0
    w.garage_page=""
    w.garage_focus=0
    w.garage_results=false
    w.free_play=false
    w.sync_wallet()
    return true
