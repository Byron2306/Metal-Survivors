extends RefCounted
const P=preload("res://Career/progression.gd")
const MODES=["rush","endless","setlist"]
const TITLE={"rush":"Boss Rush","endless":"Endless Tour","setlist":"Custom Setlist"}

static func unlocked(c):
    return not c.locked and not c.transient and ((c.slot=="Sandbox" and OS.is_debug_build()) or not c.data.get("endings",{}).is_empty())

static func legal(queue):
    if not queue is Array or queue.size()>12: return false
    for stage in queue:
        if stage not in P.stops() or queue.count(stage)!=1: return false
    return true

static func number(v):
    return typeof(v) in [TYPE_INT,TYPE_FLOAT] and v>=0 and int(v)==v

static func valid(a):
    if not a is Dictionary or not a.has_all(["queue","cursor","tier","elapsed","kills","records","last"]): return false
    if not a is Dictionary or not legal(a.get("queue",[])): return false
    for key in ["cursor","tier","elapsed","kills"]:
        if not number(a.get(key,0)): return false
    if a.get("tier",0)>2 or a.get("cursor",0)>a.get("queue",[]).size(): return false
    if not a.get("records",{}) is Dictionary: return false
    for key in a.get("records",{}):
        var row=a.records[key]
        if not row is Dictionary: return false
        for field in ["runs","wins","best","fast","time","kills"]:
            if not number(row.get(field)): return false
    var last=a.get("last",{})
    if not last is Dictionary: return false
    if not last.is_empty():
        if last.get("mode") not in MODES or last.get("outcome") not in ["win","loss","quit","interrupted"]: return false
        for field in ["time","kills","score"]:
            if not number(last.get(field)): return false
    return true

static func state(d):
    if not d.has("encore"):
        d.encore={"queue":[],"cursor":0,"tier":0,"elapsed":0,"kills":0,"records":{},"last":{}}
    return d.encore

static func key_for(mode,a):
    if mode!="setlist": return mode
    return "set/%d/"%int(a.tier)+",".join(a.queue)

static func ready(c,queue,tier):
    if not unlocked(c) or not legal(queue) or queue.is_empty() or tier not in [0,1,2]: return false
    for stage in queue:
        if not c.D.allowed(c.data,stage,tier,true): return false
    return true

static func compose(c,queue,tier):
    if not ready(c,queue,tier) or not c.data.run.is_empty(): return false
    var a=state(c.data)
    a.queue=queue.duplicate()
    a.tier=tier
    a.cursor=0
    a.elapsed=0
    a.kills=0
    return c.save()

# A temporary copy runs the ordinary combat, pickups and reward code.
# Only the mode result and playlist checkpoint cross back to the owner.
static func arm(c,mode):
    if mode not in MODES or not unlocked(c) or not c.data.run.is_empty() or c.host!=null: return null
    var a=state(c.data)
    if mode=="setlist" and (not ready(c,a.queue,int(a.tier)) or a.cursor>=a.queue.size()): return null
    var guest=c.get_script().new()
    guest.host=c
    guest.mode=mode
    guest.slot=c.slot
    guest.limits=c.limits
    guest.plus=c.plus
    guest.data=c.data.duplicate(true)
    return guest

static func settle(c,outcome):
    var owner=c.host
    if c.transient:
        c.data.run.outcome=outcome
        c.data.last=c.data.run
        c.data.run={}
        return true
    var r=c.data.run
    var a=state(owner.data)
    var mode=c.mode
    var score=int(r.get("champions",0))
    var ms=maxi(1,roundi(c.live_seconds*1000))
    var kills=int(r.kills)
    var win=outcome=="win"
    if mode=="rush" and win and score!=13: return false
    if mode=="endless" and win: return false
    if mode=="setlist":
        if win:
            a.cursor+=1
            a.elapsed+=ms
            a.kills+=kills
        score=int(a.cursor)
        win=win and score==a.queue.size()
        if win:
            ms=int(a.elapsed)
            kills=int(a.kills)
    var k=key_for(mode,a)
    var row=a.records.get(k,{"runs":0,"wins":0,"best":0,"fast":0,"time":0,"kills":0})
    row.runs+=1
    row.best=maxi(row.best,score)
    row.kills=maxi(row.kills,kills)
    row.time=maxi(row.time,ms)
    if win:
        row.wins+=1
        if row.fast==0 or ms<row.fast: row.fast=ms
    a.records[k]=row
    a.last={"mode":mode,"outcome":outcome,"score":score,"time":ms,"kills":kills}
    r.outcome=outcome
    c.data.last=r
    c.data.run={}
    return owner.save()

static func clock(ms):
    var n=int(ms)
    return "%02d:%02d.%02d"%[int(n/60000.0),int(n/1000.0)%60,int(n/10.0)%100]
