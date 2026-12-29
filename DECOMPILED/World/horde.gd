extends RefCounted
# One flow per clearance. Coordinates are unwrapped. Only the obstruction mask repeats.
const W=72
const H=48
const STRIDE=74
const COUNT=3700
const STEPS=[-1,1,-STRIDE,STRIDE]
var step:Vector2
var origin:Vector2
var period:Vector2
var blocked=PackedByteArray()
var links=PackedInt32Array()
var queue=PackedInt32Array()
var stamp=Vector2i(99999999,99999999)
var start:Vector2i
var builds=0
var connected=false
var fixed=Vector2.ZERO

func cell(p:Vector2) -> Vector2i:
    return Vector2i(((p-origin)/step).floor())

func center(c:Vector2i) -> Vector2:
    return origin+(Vector2(c)+Vector2.ONE*0.5)*step

func occupied(c:Vector2i) -> bool:
    return blocked[posmod(c.y,H)*W+posmod(c.x,W)]!=0

func configure(terrain,polys,margin:float):
    origin=terrain.origin
    period=terrain.period
    step=period/Vector2(W,H)
    blocked.resize(W*H)
    blocked.fill(0)
    links.resize(COUNT)
    queue.resize(COUNT)
    # Inflate by the actor radius and half a cell diagonal. Adjacent clear
    # cells then share a traversable edge even along a diagonal wall.
    for poly in polys:
        var points=Transform2D.IDENTITY.scaled(terrain.scale)*poly
        for ring in Geometry2D.offset_polygon(points,margin+step.length()*0.5,Geometry2D.JOIN_ROUND):
            var bounds=Rect2(ring[0],Vector2.ZERO)
            for p in ring: bounds=bounds.expand(p)
            var lo=Vector2i((bounds.position/step).floor())
            var hi=Vector2i((bounds.end/step).ceil())
            for y in range(lo.y,hi.y):
                for x in range(lo.x,hi.x):
                    var c=Vector2i(x,y)
                    if Geometry2D.is_point_in_polygon(center(c)-origin,ring):
                        blocked[posmod(y,H)*W+posmod(x,W)]=1
    var clear=blocked.find(0)
    if clear<0: return
    fixed=center(Vector2i(clear%W,clear/W))
    var reached=flood(Vector2i.ZERO,cell(fixed))
    connected=reached==blocked.count(0)
    var across=false
    var down=false
    for x in W:
        if not blocked[x] and not blocked[(H-1)*W+x]: down=true
    for y in H:
        if not blocked[y*W] and not blocked[y*W+W-1]: across=true
    connected=connected and across and down
    stamp=Vector2i(99999999,99999999)

func index(c:Vector2i) -> int:
    var local=c-start
    if local.x<0 or local.y<0 or local.x>=W or local.y>=H: return 0
    return (local.y+1)*STRIDE+local.x+1

func point(i:int) -> Vector2:
    return center(start+Vector2i(i%STRIDE-1,i/STRIDE-1))

func flood(low:Vector2i,goal:Vector2i) -> int:
    start=low
    links.fill(-1)
    var x0=posmod(low.x,W)
    for y in H:
        var base=posmod(low.y+y,H)*W
        var row=(y+1)*STRIDE+1
        for x in W:
            if not blocked[base+(x+x0)%W]: links[row+x]=0
    var head=0
    var tail=1
    var root=index(goal)
    if root==0 or links[root]!=0: return 0
    queue[0]=root
    links[root]=root
    while head<tail:
        var cur=queue[head]
        head+=1
        for offset in STEPS:
            var n=cur+offset
            if links[n]==0:
                links[n]=cur
                queue[tail]=n
                tail+=1
    return tail

func nearest(p:Vector2,away=Vector2.ZERO,minimum=0.0) -> Vector2:
    var c=cell(p)
    var best=INF
    var result=Vector2.INF
    for r in 18:
        for dy in range(-r,r+1):
            var skip=maxi(1,2*r) if absi(dy)<r else 1
            for dx in range(-r,r+1,skip):
                var q=c+Vector2i(dx,dy)
                if occupied(q): continue
                var at=center(q)
                if minimum>0 and at.distance_squared_to(away)<minimum*minimum: continue
                var cost=at.distance_squared_to(p)
                if cost<best:
                    best=cost
                    result=at
        if best<r*r*step.x*step.x: break
    return result

func ensure(target:Vector2):
    var c=cell(target)
    if stamp==c: return
    stamp=c
    builds+=1
    var goal=c
    if occupied(goal): goal=cell(nearest(target))
    flood(c-Vector2i(36,24),goal)

func waypoint(p:Vector2,target:Vector2) -> Vector2:
    ensure(target)
    var c=cell(p)
    var at=index(c)
    if at==0:
        return p.move_toward(target,90)
    if links[at]<=0: return nearest(p)
    var next=links[at]
    if at==next: return target
    var delta=next-at
    # Cut only straight runs. Turning from the middle of a cell avoids cutting corners.
    for i in 3:
        if links[next]-next!=delta: break
        next=links[next]
    return point(next)
