extends RefCounted
# One flow per clearance. Coordinates are unwrapped. Only the obstruction mask repeats.
# Keep the route window at least 1536 x 1024 world units on the tighter tours.
# W, H are a single terrain tile. cols, rows can span several tiles.
var W:int
var H:int
var cols:int
var rows:int
var STRIDE:int
var STEPS:Array
var step:Vector2
var origin:Vector2
var period:Vector2
var blocked:=PackedByteArray()
var links:=PackedInt32Array()
var queue:=PackedInt32Array()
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
    W=clampi(roundi(period.x/17.0),48,72)
    H=clampi(roundi(period.y/17.0),32,48)
    step=period/Vector2(W,H)
    cols=maxi(W,ceili(1536/step.x))
    rows=maxi(H,ceili(1024/step.y))
    blocked.resize(W*H)
    blocked.fill(0)
    # Measure clearance against each original edge. Avoid polygon offset
    # joins that can lose thin features on different engine builds.
    var radius=margin+step.length()*0.5
    for poly in polys:
        var points=PackedVector2Array()
        for vertex in poly: points.append(vertex*terrain.scale)
        var bounds=Rect2(points[0],Vector2.ZERO)
        for point_on_wall in points: bounds=bounds.expand(point_on_wall)
        bounds=bounds.grow(radius)
        var lo=Vector2i((bounds.position/step).floor())
        var hi=Vector2i((bounds.end/step).ceil())
        for y in range(lo.y,hi.y):
            for x in range(lo.x,hi.x):
                var idx=posmod(y,H)*W+posmod(x,W)
                if blocked[idx]: continue
                var p=(Vector2(x,y)+Vector2.ONE*0.5)*step
                if Geometry2D.is_point_in_polygon(p,points):
                    blocked[idx]=1
                    continue
                for edge in points.size():
                    var q=Geometry2D.get_closest_point_to_segment(p,points[edge-1],points[edge])
                    if p.distance_squared_to(q)<=radius*radius:
                        blocked[idx]=1
                        break
    # Trace each periodic component once. Retain only cells whose routes
    # reach neighbouring copies in both axes. Pockets are never spawn points.
    var seen=PackedByteArray()
    seen.resize(W*H)
    var lifted=PackedVector2Array()
    lifted.resize(W*H)
    var best=PackedInt32Array()
    for first in W*H:
        if blocked[first] or seen[first]: continue
        var cells=PackedInt32Array([first])
        seen[first]=1
        lifted[first]=Vector2(first%W,first/W)
        var east=false
        var south=false
        var head=0
        while head<cells.size():
            var cur=cells[head]
            head+=1
            for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
                var next=lifted[cur]+d
                var j=posmod(int(next.x),W)+W*posmod(int(next.y),H)
                if blocked[j]: continue
                if not seen[j]:
                    seen[j]=1
                    lifted[j]=next
                    cells.append(j)
                else:
                    var diff=next-lifted[j]
                    if absf(diff.x)==W and diff.y==0: east=true
                    if absf(diff.y)==H and diff.x==0: south=true
        if east and south and cells.size()>best.size(): best=cells
    var all_open=blocked.count(0)
    connected=not best.is_empty() and best.size()>=all_open*(0.85 if margin>20 else 0.98)
    if not connected:
        print("route gap ",margin," usable ",best.size()," / ",all_open)
        return
    blocked.fill(1)
    for j in best: blocked[j]=0
    fixed=center(Vector2i(best[0]%W,best[0]/W))
    resize_window(cols,rows)
    stamp=Vector2i(99999999,99999999)

func resize_window(w:int,h:int):
    cols=w
    rows=h
    STRIDE=cols+2
    STEPS=[-1,1,-STRIDE,STRIDE]
    links.resize(STRIDE*(rows+2))
    queue.resize(STRIDE*(rows+2))

func index(c:Vector2i) -> int:
    var local=c-start
    if local.x<0 or local.y<0 or local.x>=cols or local.y>=rows: return 0
    return (local.y+1)*STRIDE+local.x+1

func point(i:int) -> Vector2:
    return center(start+Vector2i(i%STRIDE-1,i/STRIDE-1))

func flood(low:Vector2i,goal:Vector2i) -> int:
    start=low
    links.fill(-1)
    var x0:int=posmod(low.x,W)
    for y in rows:
        var base:int=posmod(low.y+y,H)*W
        var row:int=(y+1)*STRIDE+1
        for x in cols:
            if not blocked[base+(x+x0)%W]: links[row+x]=0
    var head:int=0
    var tail:int=1
    var root:int=index(goal)
    if root==0 or links[root]!=0: return 0
    queue[0]=root
    links[root]=root
    while head<tail:
        var cur:int=queue[head]
        head+=1
        var n:int
        n=cur-1
        if links[n]==0:
            links[n]=cur
            queue[tail]=n
            tail+=1
        n=cur+1
        if links[n]==0:
            links[n]=cur
            queue[tail]=n
            tail+=1
        n=cur-STRIDE
        if links[n]==0:
            links[n]=cur
            queue[tail]=n
            tail+=1
        n=cur+STRIDE
        if links[n]==0:
            links[n]=cur
            queue[tail]=n
            tail+=1
    return tail

func nearest(p:Vector2,away=Vector2.ZERO,minimum=0.0,reject=Callable()) -> Vector2:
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
                if cost<best and (not reject.is_valid() or not reject.call(at)):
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
    flood(c-Vector2i(cols/2,rows/2),goal)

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
